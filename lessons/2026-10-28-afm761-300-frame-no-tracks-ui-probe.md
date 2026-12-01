---
id: afm761-300-frame-no-tracks-ui-probe
type: lesson
status: candidate
scope: project:algommw
domain: radar-viz
tags: [algommw, afm761, tracking, ui-probe, screenshot, test-data]
triggers:
  - "用 afm761 的短片段（如 300 帧）跑 UI 截图/探针，想验收航迹表、轨迹线或选中航迹"
  - "探针输出 `afm761 帧 300 检测 24 航迹 0`，航迹面板/轨迹层是空的（失败信号）"
  - "给 algommw 跟踪相关界面选验收数据段，纠结用 sr61 还是 afm761"
  - "看到 0 航迹就想改渲染/数据绑定，先怀疑 UI 出 bug（失败信号）"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f1d2b0b4-b1a4-43e7-b44f-fb284daab039
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: [algommw-ui-probes-offscreen-sentinel, algommw-viz-check-offline-full-chain, differential-probe-empty-arms-baseline-first, track-param-sweep-window-truncates-lifetime]
---

# afm761 跑到帧 300 时是 `检测 24 / 航迹 0`：验航迹 UI 前先确认目标帧有航迹

**主张**：本次用 afm761 数据跑 UI 截图探针，输出里有 `afm761 帧 300 检测 24 航迹 0`——这一帧没有航迹可供渲染。验收航迹表、轨迹线、选中航迹这类界面时，不能只凭“探针跑完/截图非空”收口；先确认所截的那一帧 `航迹 > 0`，否则空面板既可能是数据段没覆盖航迹，也可能是 UI 没画出来，两者分不开。

**为什么**：航迹数为 0 时，航迹列表、轨迹层、选中航迹都走空分支；此时断言“面板存在/截图落盘”仍然会通过，但完全没有覆盖航迹渲染路径，是典型的空验收（同类空读数问题见 `differential-probe-empty-arms-baseline-first`）。同时，把 0 航迹误读成渲染 bug 会让人去改 UI 代码，而实际只是选错了帧/片段。

**证据（本会话切片，命令 ↔ 结果）**：

- 创建/运行真窗口截图探针 `shot_new.py` 的那条命令被 600 s 工具超时转后台（任务 `bvaevh5ry`）。
- 随后读该任务输出：`$ cat /private/tmp/claude-501/-Users-zodyne-Dev-algommw/f1d2b0b4-b1a4-43e7-b44f-fb284daab039/tasks/bvaevh5ry.output | tail -3; ls -la /private/tmp/claud…` → `afm761 帧 300 检测 24 航迹 0 → /private/tmp/.../scratch…`

**边界 / 反例**：

- 只实测了一次、一个点（帧 300）；没有继续看 301 帧之后是否出现航迹，也没有证明原因是航迹起始未完成、数据本身无目标，还是探针配置/过滤导致。不能外推成“afm761 全段没有航迹”。
- `检测 24 / 航迹 0` 是探针打印的计数，未核对口径（单帧还是累计、是否经过 UI 侧过滤）。
- 0 航迹也可能是链路真实状态；本条只要求“验收航迹 UI 时先确认有航迹”，不主张 0 航迹是 bug。

**失败信号**：

- UI 探针/截图日志出现 `航迹 0`，但汇报里写“航迹界面验收通过”。
- 航迹面板空白、轨迹层没有线，第一反应是改绘制代码，而没有先打印目标帧的航迹数。
- 用 300 帧短片段（或只截一帧）作为跟踪相关 UI 的唯一验收样本。
