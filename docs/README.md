# 罗德里仓库导航

2026-12-27 02:16 北京时间（UTC+8）更新 · [返回当前分支首页](../README.md)

## 下载与源码

| 用途 | 入口 | 内容 |
|---|---|---|
| 安卓安装 | [移动版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/m11-ux-apk) · [热修版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/m11-hotfix-apk) · [平衡版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/m11-balanced-apk) | 三条独立的 APK 下载分支，按版本选择 |
| 替换脚本和场景 | [下载 M11 压缩包](https://github.com/qq416423-eng/rodri-5.0-remake/raw/refs/heads/download-m11/Rodri-M11-gd-tscn.zip) | 包含 gd 和 tscn 两个完整目录，含商队和村民打听行情修复。请先备份同版本工程 |
| 打开完整工程 | [M11 修复版](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes) · [M11 原分支](https://github.com/qq416423-eng/rodri-5.0-remake/tree/ux/m11-mobile) · [主线](https://github.com/qq416423-eng/rodri-5.0-remake/tree/main) | 在目标分支选择 Code → Download ZIP，解压后用 Godot 4.3 导入 project.godot |
| 查看当前分支 | [脚本](../gd/) · [场景](../tscn/) | 两个目录需配合工程资源使用 |

下载分支中的文件是打包时的快照。源码更新后，旧安装包不会自动同步。

## 经营设计

> **实装入口 · 2026-12-27 02:16 北京时间（UTC+8）**　[第一阶段完整任务书](./经营支柱-v3/00-第一阶段制作任务书-2026-12-26-2307-UTC8.md) · [后续五阶段细则](./经营支柱-v3/00B-第二至六阶段制作细则.md)  
> 全项目共六阶段。1A、1B、1C、1D 同属第 1/6 阶段。已有 impl/economy-1b 的接手者优先看任务书第 2、8、9、10 节，保留已有成果、补未通过项。旧委托的范围与停工指令仅供历史查阅。

| 阅读目的 | 文档 |
|---|---|
| 核对已有机制 | [第十八轮与 6.1 现状](./经营支柱-当前版本设计-2026-12-17.md) · [6.1 内测说明](./说明-6.1内测重置版.md) |
| 历史设计参考 | [合并交接稿](./经营支柱-v3/转交AI.md) · [08 玩家走后的队伍与钱粮](./经营支柱-v3/08-玩家走远后的队伍与钱粮-2026-12-24-0426-UTC8.md) · [06 按现有进度改造](./经营支柱-v3/06-AI接手与现有市场改造-2026-12-24-0008-UTC8.md) · [07 八段剧情与判定](./经营支柱-v3/07-水晶之河剧情与后台判定-2026-12-24-0008-UTC8.md)。先查市场分支的一趟村民买卖 |
| 新增玩法设计，待验证 | [v3.2 总纲](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/docs/经营支柱-v3/README.md) · [04 当面交易与接手验收](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/docs/经营支柱-v3/04-两个集日与接手验收-2026-12-23-1205-UTC8.md)。先对照同一笔买卖，再决定改哪些代码 |
| 地方特色与长期项目 | [05 水晶之河与七项工程](./经营支柱-v3/05-水晶之河与七项工程-2026-12-23-2243-UTC8.md) · [v1.1 原始草案](./《经营支柱》设计文档（草案%20v1.1）.txt)。当面买卖通过后先试一次牵线，其余内容按条件选取 |
| 对照试验 | [市场试验快照 93fb0e5](https://github.com/qq416423-eng/rodri-5.0-remake/tree/93fb0e5746396f63208236a0ea695be850249ac1)，用于核查已有实现和差异 |
| 追溯早期思路 | [同行系统](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营思路-01-同行系统-2026-12-19-2257-UTC8.md) · [v2 草案与 132 款游戏参考](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/经营支柱-v2) |

## 开发交接与历史分支

- [主线交接](./交给下一个AI-先读这里.md) · [历轮更新](./更新公告-第五轮至第十七轮-简介.md) · [第十八轮修复](./说明-第十八轮-货铺触控修复.md)
- [M11 战斗与压测](https://github.com/qq416423-eng/rodri-5.0-remake/blob/codex/m11-mobile-save-fixes/AI_HANDOFF.md) · [移动端](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/M11-mobile.md) · [热修](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/M11-hotfix.md) · [平衡](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-mobile-save-fixes/docs/M11-balance.md)
- 其他版本与专项资料　[6.1](https://github.com/qq416423-eng/rodri-5.0-remake/tree/rodri-6.1) · [主线存档修复](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/main-save-fixes) · [骑兵节点](https://github.com/qq416423-eng/rodri-5.0-remake/tree/downloads/cavalry-nodes-1)
- 经营开发记录　[交易](https://github.com/qq416423-eng/rodri-5.0-remake/tree/feat/econ-m4-trade2) · [经济修复](https://github.com/qq416423-eng/rodri-5.0-remake/tree/fix/m11-economy) · [后续修复](https://github.com/qq416423-eng/rodri-5.0-remake/tree/fix/m11-followup) · [平衡调整](https://github.com/qq416423-eng/rodri-5.0-remake/tree/balance/m11-economy)
- [市场后台试点](https://github.com/qq416423-eng/rodri-5.0-remake/tree/codex/m11-market-background) 已撤回。继续讨论请从上方 v3.2 进入。
