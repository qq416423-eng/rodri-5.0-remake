# 骑兵战场优化 · Godot 4.3

本分支以 93fb0e5 为基线，合入 600 骑兵对照 APK 的 B 组优化。正常游戏入口仍为 GameRoot2.tscn。无需安装对照 APK，未加入测试按钮。

- 默认使用 Rust 计算士兵之间的分离，脚本保留节点访问、存活判断、碰撞和战斗逻辑。若扩展类不可用或战场根节点有变换，使用原脚本算法。可将 project.godot 的 rodri/rust_crowd 设为 false 后重启以关闭原生分离。
- 同时包含 DamageRoot 飘字直接绘制，以及音效、扬尘、飘字的主线程处理组调整。
- 首次打开请让 Godot 完成导入。内含 Android arm64-v8a 和 Linux x86_64 的预编译 GDExtension；未提供 Windows、macOS、32 位 Android 库。安卓应通过 Godot 的 ARM64 导出流程打包。仅复制 gd 文件不会安装扩展。
- 需要重新编译时使用标准单精度 Godot 4.3 和 Rust 1.90。在 Linux 工程根目录执行 bash native/crowd/build.sh。若同时生成安卓库，设置 ANDROID_NDK_HOME 指向 NDK r27d 并执行 bash native/crowd/build.sh android。锁定依赖见 Cargo.lock。重新导入前请关闭使用该库的编辑器。

## 实验分支说明

本分支额外开启了 Rust 图层变化检查。基准版本在 optimize/cavalry-rust-fx。实验数据与限制见 [RUST-LAYERS.md](RUST-LAYERS.md)。内置单测在 tests/CheckLayers.gd，复测时复制至工程 tools 目录，完成 Godot 导入后执行 `godot43 --headless -s res://tools/CheckLayers.gd`。请勿将实验版库单独覆盖到基准分支。
