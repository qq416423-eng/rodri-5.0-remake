# 战场士兵节点预算验证

基线为 `cc58440`，使用 Godot 4.3 stable Linux x86_64。每帧对每个在树内的 BSSoldier 递归调用现有探针的 `_count()`，包括士兵根节点、内部子节点、英雄标记、特效及已阵亡单位。38 是逐人检查值。运行游戏时没有超额隐藏、强制删除特效或限制飘字数量的逻辑。绘制命令和资源仍消耗内存与渲染时间。

| 队伍或场景 | 人数 | 帧数 | 基线单人峰值 | 优化单人峰值 | 优化后超出 38 次数 |
|---|---:|---:|---:|---:|---:|
| default | 5 | 1500 | 91 | 31 | 0 |
| firearm | 12 | 1500 | 77 | 31 | 0 |
| stress | 81 | 1500 | 115 | 32 | 0 |
| cavalry | 49 | 1500 | 91 | 30 | 0 |
| effects | 5 | 260 | 77 | 31 | 0 |

共 221800 次单人帧采样。默认场景第 60 帧的范围从 45～58 降为 24～29，81 人场景同帧士兵子树合计从 3670 降为 1952。战斗后段存在随机波动，重复跑原版也会产生差异。表中是一次实测，不能据此推算手机帧率或所有地图的绝对峰值。

## 主要改动

- 角色、受击区和骑兵感应区各自直接持有原来的形状资源。13 种状态按需创建为脚本对象。增益状态使用独立的资源副本，地形结算由既有管理器处理。
- 英雄头像保留两条原生径向进度条，复用装备、颜色和头盔开关。士兵的飘字、图标、受击和附着物按层绘制，每次触发分别计时。气泡分别淡出。尸体清理和退出时释放画布。
- 等待和马匹淡出沿用原动画资源。音效按需创建，指令线继续在每个物理帧更新。原调试变量 `LIGHT_OFF=1` 改为预先创建全部状态对象。
- 补齐状态机缺失的 stop 和 start 方法，供既有撕咬技能暂停和恢复状态。未修改伤害、速度、触发概率和存档格式。

## 复测

从项目根运行，命令中的 godot 指 Godot 4.3。基线工程需复制新版 tools/ProbeBudget.tscn 和 tools/probe_budget.gd。旧版超预算时测试会以 1 退出。

```bash
godot --headless --import
for team in default firearm stress cavalry effects; do
  PROBE_TEAM=$team godot --headless --fixed-fps 60 res://tools/ProbeBudget.tscn
done
godot --headless --fixed-fps 60 res://tools/ProbeZeroCost.tscn
PROBE_PHYSICS_REPLAY=tools/phys_seq_baseline.txt godot --headless --fixed-fps 60 res://tools/Probe.tscn
mkdir -p /tmp/shots
PROBE_TEAM=effects PROBE_SHOT_DIR=/tmp/shots godot --rendering-method gl_compatibility --audio-driver Dummy --resolution 704x352 --fixed-fps 60 res://tools/ProbeBudget.tscn
```

- 对照普通回放第 60、300、600、900 帧，双方存活数、各单位血量、行动、状态及整数坐标一致。
- 固定特效场景使用 Mesa llvmpipe 渲染，第 61～110、129、185、210、241 帧共 54 对 PNG 逐字节一致。覆盖英雄头像和血条、双方气泡、涉水、选择、焦点、暴击、MISS、状态图标、等待和眩晕。自由战斗的随机台词、动画和结果没有逐帧一致性保证。
- ProbeZeroCost 通过 27 项检查。主场景运行 180 帧。仍能观察到基线中的 UID 回退和退出资源未释放提示。未做 Android 真机长时间游玩或全技能、全地图验证。
