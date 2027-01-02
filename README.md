# RODRI 5.0 重置版 · 经营支柱版

**[初入大陆 · 新手、新功能、支线与回归引导任务书](docs/onboarding/README.md)**　2027-01-03 02:35 北京时间　仅方案，未实装。源码基线 `85e74f77`。　[教学在哪里](docs/onboarding/01-experience.md#玩家从哪里学) · [操作引导与易错步骤](docs/onboarding/10-actions.md) · [选一条路试读](docs/onboarding/09-threads.md#出门前的两块面包) · [新功能怎样教](docs/onboarding/07-feature-learning.md) · [60 组玩家问题](docs/onboarding/08-feature-catalog.md) · [支线与对白](docs/onboarding/02-stories.md) · [成就与旧档](docs/onboarding/03-achievements.md) · [96 项验收](docs/onboarding/05-acceptance.md) · [真人观察表](docs/onboarding/playtest.tsv)

**[城村供需与地方生计 · 进度与复测](docs/经营支柱-v3/04-城村供需与地方生计.md#当前进度与复测)**　2026-12-29 北京时间核对 `fix/economy-delivery-regressions` 的 `8803301d`。三项交付部分完成，先修直卖地点、背包和地方账。　[自建商队设计](docs/经营支柱-v3/04-城村供需与地方生计.md#自建商队)

[经营设计总纲](docs/经营支柱-v3/README.md)　·　[全部版本与文档](docs/README.md)　·　[历史 M11 下载](docs/README.md#下载与源码)

《罗德里》5.0 重置版（Godot 4.3）加上「经营支柱」玩法的工程。战斗与手机压测先读 [AI 交接文档](AI_HANDOFF.md)。查已有经营功能与验收记录见[经营支柱与市场总任务清单](docs/经营支柱-v3/00-经营支柱与市场总任务清单.md)。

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

经营支柱版已做到第十八轮（2026-12-15），`export_presets.cfg` 版本号 45。设计草案、实现提示词和交接文档都在 `docs/`，战斗与手机压测先读 [AI 交接文档](AI_HANDOFF.md)。经营系统从 [原交接入口](docs/交给下一个AI-先读这里.md) 开始。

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
