# 罗德里 5.0 重置版 · 战斗优化交接

本页给接手工程的人或 AI 使用。读完第 1、2 节先运行一次菜单，再根据任务跳转。当前工作基于经营支柱版第十八轮。战斗已合入骑兵压测、索敌和本轮节点更新优化。原有经营玩法的设计与进度从 [经营交接入口](docs/交给下一个AI-先读这里.md) 继续读。两条线都要保留。

## 1. 拿到文件，识别版本

**最省事的起点是解压 rodri-nodes-source.zip，使用第 2 节命令导入，再打开 Rodri/project.godot。** 同级 Checks 存放测试工具和数据，请留在工程外。完整源码已含全部修改，无需再覆盖小包。单独下载本页时，把它和源码一起交给下一个 AI 即可。

|手里有什么|如何继续|
|---|---|
|小型交接包 rodri-nodes-handoff.zip 加原仓库|在原工程外单独解压，使用 Python 3.11 运行 `python3 restore_project.py "/原版工程路径"`。它读取旧资源和 changes.zip，校验后新建 Rodri。旧工程原样保留。已有本地修改时先保存，另行合并。|
|本轮完整源码|使用 Rodri 目录。压缩包不带 Git 历史和导入缓存。Android 预设已去掉签名配置，默认使用独立压测包名并导出未签名包。|
|仓库 qq416423-eng/rodri-5.0-remake 的 cc58440|新建工作分支，解压 rodri-nodes-all.zip 到含 project.godot 的目录，共 10 个 GD。或在干净的 cc58440 上用 git apply 应用 rodri-nodes.patch，补丁只含运行脚本。|
|上一版索敌源码 9139e13|只需 rodri-nodes-update.zip，共 3 个 GD。保留上版其余文件。|
|别的分支、有本地修改的副本|先备份并用 git diff 比对，再按文件合入。不能按照同名文件直接判断版本。|
|手机 APK 或导出的 assets|可试玩并检查 assets/gd。编译后的场景、project.binary 和导入纹理无法直接作为本文所用的编辑工程，请配合完整源码。|

文件例子为 `gd/game/soldier/BSSoldier.gd`。放在工程中是 `res://gd/game/soldier/BSSoldier.gd`，在本次 APK 内是 `assets/gd/game/soldier/BSSoldier.gd`。别套成 gd/gd 或 assets/assets。rodri-nodes-assets.zip 自带 assets/ 根目录，是本轮 APK 内全部游戏资源，不含 Android 启动程序、签名或原始编辑缓存。不能直接安装，也不要和其他版 APK 混用。GD 小包只含运行代码，工具与文档随完整源码提供。仓库未必含这里的本地提交，先核对文件。

历史顺序为 `cc58440` → `e635280` → `5796d72`（已撤销 38 节点试验）→ `ccf1dc9`（压测、合成与动画）→ `9139e13`（索敌）→ 本轮。不要叠加旧的 38 节点包。此前出现过冲锋后不动和姿势僵住。现在保留人物、坐骑、英雄与物理节点。隔离测试仅在副本内解绑资源、移出物理空间、暂停播放器或摘下子树。

## 2. 第一次启动

用 **Godot 4.3 stable 标准版**，官方构建 77dcf97d8，项目使用 gl_compatibility。不要用系统里其他版本的编辑器批量重存资源。以下命令使用 Linux、Bash、Python 3，目录名可以替换。Windows 可先用 Godot 项目管理器导入 project.godot，等待资源扫描结束，关闭再打开一次项目，按 F5 从主菜单启动。

```bash
cd Rodri
export GODOT=/absolute/path/to/Godot_v4.3-stable_linux.x86_64
"$GODOT" --version
# 给测试进程单独的用户目录，避免动到玩家存档
export XDG_DATA_HOME="$(mktemp -d)"
"$GODOT" --headless --path . --import > ../first-import.log 2>&1
"$GODOT" --headless --path . --import > ../second-import.log 2>&1
grep -E 'SCRIPT ERROR|^ERROR:' ../second-import.log || true
"$GODOT" --path .
```

没有桌面时，运行下方冒烟测试。空目录首轮导入时，自动加载场景可能先于纹理缓存就绪，日志会出现 .ctex 打不开及跟随的 preload、Parse Error。让首轮完整跑完。判断能否启动时以第二轮日志和动画探针为准，仍有缺失则检查文件路径与大小写。导入后确认 .godot/imported 和 .godot/global_script_class_cache.cfg 已生成。项目历史资源存在 UID 解析警告，部分会按 res:// 文本路径回退。检查日志中是否另有 SCRIPT ERROR、Parse Error、Failed loading resource。测试进程退出时的 RID、ObjectDB 和 resources still in use 提示仍需追踪，不能只看退出码，也不能把退出提示当成战斗过程中已证实的持续泄漏。

```bash
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 600 res://tscn/test/TestBattleScene.tscn
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 3900 res://tools/ProbeAnimEquivalence.tscn
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 3900 res://tools/ProbeChargeEquivalence.tscn
"$GODOT" --headless --path . --fixed-fps 60 --quit-after 3900 res://tools/ProbeMenuTeam.tscn
```

直接进 TestBattleScene 使用默认测试队伍，可能停在布阵。600 人要从主菜单点「压力测试」下的「五星骑兵 300 vs 300」，或用 Checks 里的脚本。点弓兵可做另一种负载对照。观察左上或右上 FPS、存活数和返回主菜单按钮，退回后再进一次。

## 3. 从界面追到战场

|需要改的地方|先打开的文件和入口|
|---|---|
|主流程|project.godot 指向 tscn/game/GameRoot2.tscn。根脚本在 **tscn/game/GameRoot2.gd**。StartInterface 子场景用信号进入新游戏或存档。|
|压测按钮|gd/game/StartInterface.gd 预加载 gd/game/StressTestButtons.gd。后者在 _ready 新建顶部布局，_add_button 连接 pressed。_start_stress_test 构造双方独立的字典，清空英雄，显示加载页，再切到测试场景。|
|压测启动与统计|gd/data/test/TestTeamData.gd 保存测试双方静态数组。gd/test/TestBattleScene.gd 在 _ready 读取并清理 auto_start_battle，设置平原与初始距离，调用 _auto_start_battle。_process 每约一秒按实际经过时间刷新 FPS。返回菜单走 _return_to_menu。|
|整场战斗|gd/game/BattleScene.gd 的 init 创建玩家、同盟和敌军，维护 living_*_soldier_node_list。查找 SoldierCrowdPhysics、SoldierBodyCompositeRenderer 的挂载位置。_update_dynamic_physics_fps 动态调整物理频率，离场走 _restore_physics_fps。|
|单位与英雄|tscn/game/soldier/BSSoldier.tscn 为基座。同目录 BSSoldierPlayer、Enemy、Teammate 和各自 HeroOrLeader 变体继承基座。共同逻辑在 gd/game/soldier/BSSoldier.gd。BSSoldierProp.gd 的 init、init2 组装战场属性。|
|兵种数据|gd/data/bsInfo/RegularSoldierData.gd 的 regular_soldier_list 才注册了 RegularSoldierData。gd/config/RegularSoldierData.gd 是备份。gd/global/GlobalSoldierInfo.gd 构建字典与缓存。组队另看 gd/util/TeamUtils.gd，兵种判定看 gd/util/SoldierUtils.gd。|
|世界与存档|gd/game/MWorldScene.gd、gd/data/wsInfo/WSData.gd、gd/global/GlobalSave.gd。经营记账看 gd/util/EconomyUtils.gd。涉及读档或经济时先读 docs/交接文档-总.md，按相关 `tscn/test/Econ*` 场景实测。|

**示例任务，临时改为 100 对 100。** 在副本里把 StressTestButtons.gd 的 COUNT 调到 100，并同步修改两个按钮标题。当前 COUNT 同时影响两种队伍。只想改骑兵时，把人数作为 _start_stress_test 的参数并让双方使用同一个值。运行后确认存活数是 100 vs 100。提交前决定是否保留该测试规格，并同步测试断言。Checks 的独立压测用 PER_SIDE，改菜单不会改脚本的默认人数。

默认骑兵数据为 `regular_soldier_0053`、`horse_0001`、`oh_lance_0016`，初始距离 3000。弓兵为 `regular_soldier_0013`、`th_bow_0001`。需要测试英雄时，在测试副本中参照 TestTeamData 的英雄数据填充双方列表，避免被 _start_stress_test 清空。标准 600 骑兵场没有英雄，英雄显示由独立画面测试覆盖。

## 4. 改战斗时必须一起看的调用

下面的短文件名都位于 gd/game/soldier，另有标注的除外。

1. **状态和移动。** BSSoldierStatusMachine.gd 在物理帧调用当前状态的 action()。轻量状态对象不在场景树里，靠 _build_light_state_objects 显式绑定 soldier_node，_exit_tree 释放。change_status 还会调用 exit_status、enter_status 或 enter_necessary。添加状态要一并检查枚举、状态注册表、退出路径、动画和不可中断列表。
2. **冲锋和收招。** 重点跟踪 BSSoldierStatusMachineMoveToEnemy → LanceMove → LancePackUp → BSSoldier.lance_pack_up_finish() → handle_search_enemy()。收招完成依赖 BSSoldier.tscn 里的动画方法轨道。状态方法可能在内部再次切换状态。索敌后要先确认当前状态，再决定是否继续本帧移动。发现冲锋后站住时，先记录存活状态、当前动作、attack_target 是否有效、velocity、人物和马的动画名、帧号及收招回调是否执行。
3. **索敌。** BSSoldier 的 search_enemy、_physics_shape_search、_can_search_nearby、_nearby_melee_target 和 BattleScene.get_melee_grid 配套。普通近战先看 88 像素邻域，阵营网格边长 124，按需每 3 到 6 个物理帧更新。最终选择仍读实时位置、存活和锁定。守卫区、移动射击、木墙等条件会走原有路径。低物理频率的途中复查在 MoveToEnemy.action，保留失败时的原目标。动索敌时要一起观察攻击人数、近处锁定比例、长追人数和全队分散半径。
4. **人群分离。** BSSoldier.move2 经过 _move_and_slide_physics 进入 SoldierCrowdPhysics.move_soldier。障碍近处仍走引擎移动。16 像素分离网格、64 像素障碍网格与索敌网格独立。登记或移除士兵时要使 _roster_dirty 生效。重建障碍后调用 refresh_obstacle_grid()。分离按登记顺序先同格再邻格，并立即写回位置，重排序会改变后续碰撞。
5. **朝向和避障。** 上下身方向独立，可边走边射。保留 5 条探测方向与帧末查询、下一帧末应用的时序。木墙是 StaticBody2D，不能传给仅接受 BSSoldier 的互相锁定判断。本轮已在调用前区分目标类型。
6. **动画和画面。** SoldierAnimationOptimizer.gd 只合并逐键一致的离散帧轨道。_body_frame、_shared_frame 的 setter 在 BSSoldier.gd。保留 RESET、死亡片段、方法轨道和不同步的独立帧。SoldierBodyCompositeRenderer.gd 按四相轮转，每帧刷新一组。身体五层共享帧，影子、两件装备独立。颜色、偏移、显隐和换装可能在身体帧不变时发生。裁剪缓存必须随布局失效。SoldierBodyComposite.gdshader 只用八层，BShield 独立画，避免部分设备第九个采样器显示白块。

本轮实际改变的运行文件只有 BSSoldier.gd、SoldierCrowdPhysics.gd、SoldierBodyCompositeRenderer.gd。节点隔离、插桩、帧率固定和造兵脚本都留在测试端。已有压测界面则是有意保留的可玩入口。

## 5. 如何验证一次改动

先备份完整源码或建本地 Git 分支。**先用原样的 Rodri 跑一次 Checks/prepare.sh**。它只在 Checks 下建测试副本，用随包的三个旧脚本还原索敌版并校验 796 个文件。以后改过其他 GD 文件时，保留原基线，重新从当前源码建新的测量副本。请勿在游戏目录内解压 Checks，也不要在符号链接的测试目录中使用编辑器重导入资源。

```bash
# 从解压目录进入 Checks。GODOT 必须为 4.3 可执行文件的绝对路径
cd ../Checks
export GAME="$(realpath ../Rodri)"
export CPU="$(python3 -c 'import os; print(min(os.sched_getaffinity(0)))')"
bash prepare.sh "$GAME"
python3 ship/regression.py "$GAME" --godot "$GODOT" --results rerun
python3 body/run_body.py "$GAME" "$GODOT"
bash crowd/run.sh -- --test-only
# 可选。Linux 下需 Xvfb 和 Mesa，旧新使用同一图形驱动
bash visual/run.sh perf/base old
bash visual/run.sh perf/new current old
# 冻结行军现场，逐项关闭，再单独验证移除节点的影响
bash iso/run.sh isolate
bash iso/run.sh detach
# 真实战场单核计时。外部测试固定 15 Hz，菜单与正式战斗仍用动态更新
bash perf/run.sh base base3
bash perf/run.sh new new2
bash perf/run.sh new new3
bash perf/run.sh base base4
python3 perf/report.py
```

若已经改过游戏，新增副本可用 `PROJECT="$GAME" bash perf/prepare.sh edited worktree`，再用 `bash perf/run.sh edited new2`。不要复用旧的 perf/new 测量新改动。基线文件和新结果保存在不同目录。测试环境、输出和扩展命令见 Checks/README.md，原始数据在 Checks/evidence。没有完整工具包时使用第 2 节仓库内自带探针。

|验收对象|看什么|
|---|---|
|脚本与选择目标|日志没有 SCRIPT ERROR。ANIM_SUMMARY、MELEE_CHECK、CHARGE_EQ 和 MENU_TEAM 的 failures 均为 0。|
|冲锋后继续行动|查看 rerun/motion-summary.json 与 motion.csv.units.csv。统计首次退出冲锋后有完整 180 帧的人数、累计位移、身体和马匹换帧。死亡或样本不足的单位另列，不能算成通过。|
|画面|321 帧像素哈希与 1,605 组状态全部对比。手动补测英雄换装、阵亡、涉水、返回菜单后重开和不同手机 GPU。|
|墙体、人群|BODY_RESULT OK，crowd 显示 PASS。重点看负坐标、同点、变换父节点、移除重加、木墙和箭塔。再进实际村庄驻卫战走一轮重建。|
|整场性能|同时看行军、接战、混战的中位数和 P95，附存活、移动和攻击人数。日志中的嵌套函数计时不能直接相加。无画面测量不能换算成手机帧率。|

**手机测法。** 同一部手机、同一缩放与镜头，关省电、保持相近温度，轮流跑新旧版各三局。首局预热后，分别记录开场行军、首次两军相撞、混战阶段的 FPS 和存活人数。对比相近人数下的读数，另记是否出现跳帧、定格、英雄丢装备、白块或触摸无响应。保留机型、Android 版本、内存与录屏设置，尽量外部拍摄以减少录屏开销。本轮未在实体手机实测。

## 6. Android 交付

测试应用显示名为「罗德里·骑兵压测」，包名 `com.amfig.rodri2.cavalrybench`。与之前索敌压测包同签名、同包名，安装时会更新该测试应用。原游戏包名为 `com.amfig.rodri2`。应用保留旧工程的存储相关权限，涉及外部路径的存档请先备份。不要把测试包当成正式渠道更新。仅支持 ARM64，目标 SDK 34，最低 SDK 21，未验证 16 KB 内存页设备。

**完整导出。** 安装 Godot 4.3 对应的 Android 导出模板、JDK 17 和 Android SDK，含 platform 34、Build Tools 34.0.0。在编辑器设置里填写 Java SDK 与 Android SDK 路径。完整源码包的 Android 预设使用脚本明文模式 0、ARM64、非 Gradle、未签名。原 Git 仓库的预设可能仍指向旧手机路径和原包名，导出测试版前要在副本中核对包名、版本号、权限、输出路径与签名选项。新建或重命名脚本、改变场景、导入资源、着色器、项目设置、权限或包名都要走完整导出。

```bash
# 在 Rodri 下，工程副本已导入，预设 Android 已关闭自动签名
"$GODOT" --headless --path . --export-release Android "$(realpath ..)/raw.apk"
```

**只有现有 gd/ 脚本变化时**，可使用同一项目、资源完全对应的旧测试 APK 生成新的未签名副本。工具拒绝脚本清单不同的包，无法验证已编译场景是否来自同一版本，场景改动请重新导出。输出文件须是新路径。下列命令与上面的完整导出二选一。

```bash
python3 tools/battle_apk.py ../previous.apk --unsigned ../raw.apk
```

**签名并复核。** 使用自己的测试密钥，命令行会交互式提示口令。不得把密钥或口令写进项目、报告或聊天。更换签名无法原位升级已有测试应用，如需并存，请在完整导出前换独立测试包名。

```bash
BT="$ANDROID_SDK_ROOT/build-tools/34.0.0"
"$BT/zipalign" -p -f 4 ../raw.apk ../aligned.apk
"$BT/apksigner" sign --ks "$MY_KEYSTORE" --ks-key-alias "$MY_ALIAS" --out ../signed.apk ../aligned.apk
"$BT/apksigner" verify --verbose --print-certs ../signed.apk
"$BT/zipalign" -c 4 ../signed.apk
python3 tools/battle_apk.py ../signed.apk
python3 ../Checks/ship/regression.py . --apk ../signed.apk --godot "$GODOT" --results ../apk-rerun
```

最终一步用 APK 中的资源启动桌面 Godot，模拟点击两种压测入口并返回。Android 的系统安装、权限、驱动、温控和真机触摸仍需单独验证。没有签名链时不承诺能覆盖安装。

## 7. 接新需求时的两个例子

**新增一组压测。** 先在 RegularSoldierData.gd 和 GlobalSoldierInfo.gd 核对 UID、星级与可用装备。再在 StressTestButtons._ready() 里用现有 _add_button 接入一个独立回调，把完整的单位字典交给 _start_stress_test。两边数组通过 duplicate(true) 分开，切换场景前显示加载页。只有骑兵场默认用 3000 的距离，特殊地图和初始距离在 TestBattleScene._ready 中根据 stress_kind 区分。给 tools/test_stress_button.gd 的按钮选择、_check_teams 和启动条件加入新分支。保持原来的骑兵、弓兵测试都能运行。若按钮放不下，分两行布局并检查最窄屏幕的可点击区域。

**修改追击选择。** 用目标已死亡、贴身就有新敌、木墙挡路、正在收招、守卫区域限制和行动中射击分别做最小用例。先在 tools/probe_charge_equivalence.gd 增加预期，再改 _nearby_melee_target 的选择规则。写目标统一走 _set_attack_target，检查原目标的锁定数量是否解除。若增加查询频率，同时记录搜索次数和每帧耗时，固定双方人数测试 15 Hz 与 60 Hz。旧数据和新数据分文件保存。不要只按杀敌数或双方平均距离判断索敌效果。

若任务改到存档，先读 GlobalSave.save、cload、_load_by_save_path 和 WSData 的缺省值处理。新增字段应兼容缺字段的旧存档，分别验证新开、旧读、另存和再加载，避免在压测按钮中触发存档写入。

## 8. 继续开发的建议

- 先读 [本轮测量](reports/nodes-600.md)、[上一轮索敌](reports/targeting-600.md) 和 [骑兵与动画](reports/cavalry-600.md)。区分“某节点存在”和“它每帧执行了什么”。本轮证据不支持为追求固定节点数继续硬删动画或碰撞。
- 下一步优先拆分 MoveToEnemy、Attack 中的耗时并检查混战长帧。保持场景、物理频率、存活与交战规模可比。若优化动画，先给每个方法事件做等价验证，保留原路径用于回退。
- 每批交付保留基线、改动清单、可直接玩的包、累计 GD、复测结果和未测事项。回退本轮可用 Checks/baseline-9139e13.zip 中的三个原文件，在备份过的对应源码上按目录还原，再重新导出或签名。不要覆盖其他未合并修改。
