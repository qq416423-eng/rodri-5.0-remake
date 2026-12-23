# 交给下一个 AI：先读这里

> **经营设计交接 · 2026-12-23 12:05 北京时间（UTC+8）**　先看 [v3.2 总纲](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/docs/经营支柱-v3/README.md) 和 [两个集日与接手验收](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/docs/经营支柱-v3/04-两个集日与接手验收-2026-12-23-1205-UTC8.md)。第一步用同样的报价推演不同的成交结果，列明现有实现与方案之间的差异。尚未批准实装。下文及历史里程碑用于查旧版本，开发顺序以新总纲为准。
>
> **查现有实现**　[12 月 17 日的版本设计](./经营支柱-当前版本设计-2026-12-17.md)和下文第三节记录第十八轮及 6.1 的状态。M11 手机修复分支已有[领地产业日结](../gd/util/EconomyIndustryUtils.gd#L1268-L1277)，现状按分支源码核实。v1.1、v2 作为原始方案和数值推演保留，后续开发次序见 v3。

这是《罗德里》5.0 重置版的游戏工程（Godot 4.3，GDScript），仓库根目录就是 Godot 项目根目录。`main` 分支是经营支柱第十八轮（`export_presets.cfg` 版本号 45）。

> **2026-12-17 最新：作者的最新可玩包是「存档6.1内测重置版」**（第十八轮 + 战斗/骑兵优化）。完整源码在 `rodri-6.1` 分支（提交 `6f62e5a`），APK 和 777 个脚本的 GD 源码包在 Release [`v6.1-beta`](https://github.com/qq416423-eng/rodri-5.0-remake/releases/tag/v6.1-beta)，说明见 `docs/说明-6.1内测重置版.md`。要做 6.1 先 `git checkout rodri-6.1` 并读该分支根目录的 `AI_HANDOFF.md`。

## 一、先读哪几份

都在 `docs/` 里：

| 文件 | 是什么 |
| --- | --- |
| `说明-6.1内测重置版.md` | 最新 APK「存档6.1内测重置版」与 `rodri-6.1` 分支源码的对应关系、下载、安装注意 |
| `《经营支柱》设计文档（草案 v1.1）.txt` | 设计草案。开头有「给 AI 读者的须知」，先读那一章 |
| `经营支柱-实现提示词.md` | 怎么按里程碑做、硬规则、实测要求 |
| `交接文档-总.md` | 现在做到哪一步、规矩、怎么跑测试和导出、已知问题 |
| `交接文档-经营草案完成进度.md` | 草案 133 条里哪些做完了、哪些没做 |
| `进度草案-2026-12-15.md` | 当时的进度草案 |
| `说明-第十七轮-性能与追踪面板合入.md`、`说明-第十八轮-货铺触控修复.md` | 最近两轮改了什么 |
| `更新公告-第五轮至第十七轮-简介.md` | 给玩家看的更新简介 |

## 二、文档里写的手机路径，对应仓库里的哪里

`经营支柱-实现提示词.md` 和 `交接文档-总.md` 是按手机上的环境写的，里面这些路径你读不到，按下表换：

| 文档里的路径 | 仓库里 |
| --- | --- |
| `/root/workspace/rodri-5.0-remake` | 仓库根目录 |
| `/sdcard/罗德里/《经营支柱》设计文档（草案 v1.1）.txt` | `docs/《经营支柱》设计文档（草案 v1.1）.txt` |
| `/sdcard/罗德里/经营支柱-实现提示词.md` | `docs/经营支柱-实现提示词.md` |
| `/root/workspace/design_round*/`、`/sdcard/Download/DSH-Go/` | 不在仓库里（各轮的方案、证据、实拍、APK 都在手机上） |
| `/sdcard/大肥鱼的生产区间/rodri-src/v60x`、`rodri-6.0-remake` | 已废弃的 6.x 代码，已清理，不在仓库里 |

## 三、已经做到哪一步

- 草案的 M0、M1、M2、M3、M7 已完成；M4、M5、M6、M8、M9、M10、M13 部分完成或已按作者后来的决定改了口径；M11、M12、M14 到 M19 未做。逐条见 `交接文档-经营草案完成进度.md`。
- 草案里的数值都是示例，试玩后已经调过一批，以代码为准。
- 仓库工作区是干净的，没有未提交改动。

## 四、跑起来

```bash
# 第一次先把资源导入进来（.godot/ 不在仓库里）
godot --headless --path . --import
# 跑单个测试
godot --headless --fixed-fps 60 --path . res://tscn/test/<名字>.tscn
```

- 测试场景在 `tscn/test/`，探针和脚本在 `tools/`。
- `export_presets.cfg` 里的签名密钥路径是手机上的（`/tmp/rodri_aosp.keystore`），换机器要改成自己的密钥，或者导出时不签名。

## 五、规矩

照 `交接文档-总.md` 第五节和 `经营支柱-实现提示词.md` 第三节。几条最容易踩的：

- 玩家是十二三岁小孩：字少、一眼看懂、反馈直接；调试开关不许出现在玩家界面；新界面不许盖住原版元素。
- 原有用词不改（军饷、德里、幸福度、周期、税率、战力、目标追踪、期限、赏金）。
- 原版跑商不改：不加货舱、不改价格规则和买卖界面、不启用临时涨跌。
- 钱只走 `WSData.get_player_money()` / `update_money()`，记账走 `EconomyUtils.record_income/record_spend`，计时只用 `WSData.system_counter`。
- 不加 Timer、自动加载，不改 `time_scale`；`ECONOMY_DEBUG`、`DEBUG_PRICE_MODIFIER_ENABLED`、`TRACK_DEBUG` 保持 false。
- 改完必须实跑验证，跑不了的如实写「没跑」。
- 一次只做一个里程碑，动手前先给方案。

## 六、仓库里没有什么

- APK、实拍截图、各轮的证据和报告。
- `.godot/` 导入缓存。
- 美术素材在另一个仓库 `qq416423-eng/rodri-assets`。
- 原始游戏 APK 和源码包在上游仓库 `qq416423-eng/rodri-5.0-remake` 的 Release `v5.0` 里。
