# RODRI 5.0 重置版 · 工作仓库

AI 助手在 `rodri-5.0-remake`（v5.0）基础上的改动产出都放这里，不占用手机本地存储。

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

## 当前任务

把人物（战场士兵 / 英雄单位）的节点数量缩减一半，功能与表现保持不变。

## 目录

| 路径 | 内容 |
|---|---|
| `gd/` `tscn/` `resource/` `tres/` `addons/` | 游戏工程本体（Godot 项目根目录就是仓库根目录） |
| `reports/` | 实测记录、改动清单、对比截图（带 `.gdignore`，不进游戏） |
| `tools/` | 测量与验证脚本（带 `.gdignore`，不进游戏） |

## 运行

```bash
# 导入资源
/opt/godot/Godot_v4.3-stable_linux.arm64 --headless --path . --import
# 跑测试战斗场景
/opt/godot/Godot_v4.3-stable_linux.arm64 --headless --path . res://tscn/test/TestBattleScene.tscn --quit-after 600
```
