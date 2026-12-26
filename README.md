# RODRI 5.0 重置版 · 经营支柱版

**当前分支 · M11 手机修复工程**　｜　[全部版本与文档](docs/README.md)　｜　[安卓安装包](docs/README.md#下载与源码)　｜　[下载 M11 脚本与场景](https://github.com/qq416423-eng/rodri-5.0-remake/raw/refs/heads/download-m11/Rodri-M11-gd-tscn.zip)

[查看 M11 修复源码](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes)　·　[经营方案 v3.2](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/docs/经营支柱-v3/README.md)　·　[AI 续做指令](docs/经营支柱-v3/开工先读.md)　·　[第一阶段完整制作任务书](docs/经营支柱-v3/00-第一阶段制作任务书-2026-12-26-2307-UTC8.md)　·　[八段经营剧情](docs/经营支柱-v3/07-水晶之河剧情与后台判定-2026-12-24-0008-UTC8.md)　·　[当面买卖验收](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/docs/经营支柱-v3/04-两个集日与接手验收-2026-12-23-1205-UTC8.md)　·　导航更新于 2026-12-27 02:16 北京时间（UTC+8）

《罗德里》5.0 重置版（Godot 4.3）加上「经营支柱」玩法的工程。战斗与手机压测先读 [AI 交接文档](AI_HANDOFF.md)。经营系统从 [第一阶段完整任务书](docs/经营支柱-v3/00-第一阶段制作任务书-2026-12-26-2307-UTC8.md) 开始。

## 来源

| 项 | 值 |
|---|---|
| 上游仓库 | https://github.com/qq416423-eng/rodri-5.0-remake |
| 基线提交 | `deaf0449f54abc70aa45c77bffa7db484fc82c91`（tag `v5.0`，2026-12-06） |
| 引擎 | Godot 4.3，渲染器 `gl_compatibility` |
| 原始游戏 APK | 上游 Release `v5.0` 的 `rodri-5.0.apk` |
| APK SHA-256 | `9c4b8836574e9a7847d5fe2a8141b05c2e3b9ac360474f19ac711d468a4944b7` |
| 原始源码包 | 上游 Release `v5.0` 的 `rodri-5.0-src.zip` |

原始 APK 和源码包体积超过 GitHub 单文件 100 MB 限制，且上游已提供，所以这里不重复存放，需要时从上游 Release 下载。

## 当前状态

经营支柱版已做到第十八轮（2026-12-15），`export_presets.cfg` 版本号 45。设计草案、实现提示词和交接文档都在 `docs/`，战斗与手机压测先读 [AI 交接文档](AI_HANDOFF.md)。经营系统从 [第一阶段完整任务书](docs/经营支柱-v3/00-第一阶段制作任务书-2026-12-26-2307-UTC8.md) 开始。

## 目录

| 路径 | 内容 |
|---|---|
| `gd/` `tscn/` `resource/` `tres/` `addons/` | 游戏工程本体（Godot 项目根目录就是仓库根目录） |
| `docs/` | 设计草案、实现提示词、交接文档、各轮说明 |
| `reports/` | 实测记录、改动清单、对比截图（带 `.gdignore`，不进游戏） |
| `tools/` | 测量与验证脚本（带 `.gdignore`，不进游戏） |

## 运行

```bash
# 导入资源
/opt/godot/Godot_v4.3-stable_linux.arm64 --headless --path . --import
# 跑测试战斗场景
/opt/godot/Godot_v4.3-stable_linux.arm64 --headless --path . res://tscn/test/TestBattleScene.tscn --quit-after 600
```
