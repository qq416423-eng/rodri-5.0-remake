# 骑兵战场优化 · Godot 4.3

本分支以 93fb0e5 为基线，合入 600 骑兵对照 APK 的 B 组优化。正常游戏入口仍为 GameRoot2.tscn。无需安装对照 APK，未加入测试按钮。

- 默认使用 Rust 计算士兵之间的分离，脚本保留节点访问、存活判断、碰撞和战斗逻辑。若扩展类不可用或战场根节点有变换，使用原脚本算法。可将 project.godot 的 rodri/rust_crowd 设为 false 后重启以关闭原生分离。
- 同时包含 DamageRoot 飘字直接绘制，以及音效、扬尘、飘字的主线程处理组调整。
- 首次打开请让 Godot 完成导入。内含 Android arm64-v8a 和 Linux x86_64 的预编译 GDExtension；未提供 Windows、macOS、32 位 Android 库。安卓应通过 Godot 的 ARM64 导出流程打包。仅复制 gd 文件不会安装扩展。
- 需要重新编译时使用标准单精度 Godot 4.3 和 Rust 1.90。在 Linux 工程根目录执行 bash native/crowd/build.sh。若同时生成安卓库，设置 ANDROID_NDK_HOME 指向 NDK r27d 并执行 bash native/crowd/build.sh android。锁定依赖见 Cargo.lock。重新导入前请关闭使用该库的编辑器。

## 冲锋索敌实验

本次以 3b73090 为基准，详细结果见 [600 人战场复测](../../reports/rust-battle-step.md)。对照包中的 A 和 B 都没有这次实验。

- 近战网格未选出目标时，冲锋单位可以调用 ChargeRoster。在场人数较少、名单包含友军合并结果或扩展不可用时，沿用脚本。每次读取实时位置、存活和围攻数，按原阵列顺序选择。增援、死亡或重置时更新缓存。后续若对存活名单做就地排序或同长度替换，也要将对应网格的 roster_size 设为 -1。
- 在 project.godot 的 [rodri] 段设置 rust_targeting=false 并重启，可以单独关闭原生索敌。人群分离由 rust_crowd 独立控制。状态读取、骑枪判定和静态障碍调整属于 GDScript 改动，切换 Rust 开关仍然保留。
- 在 Linux 上用 GODOT=godot43 bash native/crowd/tests/run.sh 可核对原生打分、无目标、同分顺序、名单重排和失效引用。测试使用临时工程，不会打开游戏存档。
