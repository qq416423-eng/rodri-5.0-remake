# 罗德里仓库导航

**[初入大陆 · 新手、新功能、支线与回归引导任务书](onboarding/README.md)**　2027-01-03 02:35 北京时间　仅方案，未实装。源码基线 `85e74f77`。　[教学在哪里](onboarding/01-experience.md#玩家从哪里学) · [操作引导与易错步骤](onboarding/10-actions.md) · [选一条路试读](onboarding/09-threads.md#出门前的两块面包) · [新功能怎样教](onboarding/07-feature-learning.md) · [60 组玩家问题](onboarding/08-feature-catalog.md) · [支线与对白](onboarding/02-stories.md) · [成就与旧档](onboarding/03-achievements.md) · [96 项验收](onboarding/05-acceptance.md) · [真人观察表](onboarding/playtest.tsv)

[返回当前分支首页](../README.md)

## 下载与源码

| 用途 | 入口 | 内容 |
|---|---|---|
| 安卓安装 | [移动版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/m11-ux-apk) · [热修版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/m11-hotfix-apk) · [平衡版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/m11-balanced-apk) | 三条独立的 APK 下载分支，按版本选择 |
| 替换脚本和场景 | [下载 M11 压缩包](https://github.com/qq416423-eng/rodri-5.0-remake/raw/refs/heads/download-m11/Rodri-M11-gd-tscn.zip) | 包含 gd 和 tscn 两个完整目录，含商队和村民打听行情修复。请先备份同版本工程 |
| 打开完整工程 | [M11 修复版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes) · [M11 原分支](https://github.com/qq416423-eng/rodri-5.0-remake/tree/ux/m11-mobile) · [主线](https://github.com/qq416423-eng/rodri-5.0-remake/tree/main) | 在目标分支选择 Code → Download ZIP，解压后用 Godot 4.3 导入 project.godot |
| 查看当前分支 | [脚本](../gd/) · [场景](../tscn/) | 两个目录需配合工程资源使用 |

下载分支中的文件是打包时的快照。源码更新后，旧安装包不会自动同步。

## 经营设计

**[城村供需与地方生计 · 进度与复测](./经营支柱-v3/04-城村供需与地方生计.md#当前进度与复测)**　2026-12-29 北京时间核对 `fix/economy-delivery-regressions` 的 `8803301d`。三项交付部分完成，先修直卖地点、背包和地方账。 上一轮六项交付见[经营支柱与市场总任务清单](./经营支柱-v3/00-经营支柱与市场总任务清单.md)。以下历史记录按各自版本阅读。

| 阅读目的 | 文档 |
|---|---|
| 核对已有机制 | [第十八轮与 6.1 现状](./经营支柱-当前版本设计-2026-12-17.md) · [6.1 内测说明](./说明-6.1内测重置版.md) |
| 历史设计讨论稿 | [v3 总纲](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营支柱-v3) → [两匹布的故事](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营支柱-v3/01-阿岚和最后两匹布-2026-12-23-0023-UTC8.md) → [收支试算](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营支柱-v3/02-市场运转与收支试算-2026-12-23-0023-UTC8.md) → [v3.1 后台生计与玩家利益取舍](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营支柱-v3/03-后台生计与玩家利益取舍-2026-12-23-0048-UTC8.md) |
| 追溯早期思路 | [同行系统](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营思路-01-同行系统-2026-12-19-2257-UTC8.md) · [v2 草案与 132 款游戏参考](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营支柱-v2) |

## 开发交接与历史分支

- [主线交接](./交给下一个AI-先读这里.md) · [历轮更新](./更新公告-第五轮至第十七轮-简介.md) · [第十八轮修复](./说明-第十八轮-货铺触控修复.md)
- [M11 战斗与压测](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/AI_HANDOFF.md) · [移动端](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/M11-mobile.md) · [热修](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/M11-hotfix.md) · [平衡](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/M11-balance.md)
- 其他版本与专项资料　[6.1](https://github.com/qq416423-eng/rodri-5.0-remake/tree/rodri-6.1) · [主线存档修复](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/main-save-fixes) · [骑兵节点](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/cavalry-nodes-1)
- 经营开发记录　[交易](https://github.com/qq416423-eng/rodri-5.0-remake/tree/feat/econ-m4-trade2) · [经济修复](https://github.com/qq416423-eng/rodri-5.0-remake/tree/fix/m11-economy) · [后续修复](https://github.com/qq416423-eng/rodri-5.0-remake/tree/fix/m11-followup) · [平衡调整](https://github.com/qq416423-eng/rodri-5.0-remake/tree/balance/m11-economy)
- [市场后台试点](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-market-background) 已撤回。继续讨论请从上方 v3.1 进入。
