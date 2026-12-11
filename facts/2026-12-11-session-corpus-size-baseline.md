---
id: session-corpus-size-baseline
type: fact
status: validated
scope: global
domain: forensics
tags: [session-corpus, jsonl, scale, pi, claude-code]
triggers:
  - "要在 ~/.pi/agent/sessions 或 ~/.claude/projects 上做全库取证、统计或批量读取"
  - "估一次会话语料扫描的代价（时间、输出体量），决定全库扫还是抽样"
  - "递归扫描被 bash-guard 以『代价失控』拦下，想知道语料规模是否真的很大（失败信号）"
  - "打算 cat / read 整份会话 jsonl，没注意单文件可到 20 MB 量级（失败信号：上下文被一份文件挤爆）"
  - "汇报『我查了全语料』之前，需要标出语料规模与抽样比例"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2eb7-7257-880b-a84e1db21711
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [candidate-review-source-uuid-on-disk, rg-o-window-search-in-jsonl-transcripts]
---

## 主张

本机会话语料的规模基线（2026-12-11 实测，同一台机）：

- `~/.pi/agent/sessions`：**1.1 GB / 727 个 `*.jsonl`**
- `~/.claude/projects`：**651 MB / 164 个 `*.jsonl`**

同一批命令里看到的单个会话文件跨度约 **167 KB → 21.8 MB**（相差两个数量级）。所以「全库裸扫」「整份 cat/read 一个会话」这两件事在量级上都不成立，取证只能靠关键词 + 限窗 + 抽样。

## 证据（本会话命令 ↔ 结果）

- `du -sh .pi/agent/sessions .claude/projects 2>/dev/null; echo "---"; find .pi/agent/sessions -name '*.jsonl' | wc -l; find .claude/projects -na…` → `1.1G	.pi/agent/sessions  651M	.claude/projects` / `---` / `      727      164`（两个 `find | wc -l` 的计数）。
- 单文件体积样本（同批 `ls -la` 输出）：`167903`（本会话自己的 jsonl）、`1063863`、`6059680`、`21780830` 字节 —— 最大的那份 21.8 MB。
- 规模还体现在内容层：对两棵树跑 `rg -o --no-filename '"timestamp":"2026-0[0-9]' -g '*.jsonl'` 后 `sort | uniq -c` → 单月（2026-09）就有 `277928` 处时间戳命中，说明「按命中逐条读」不具备可行性。

## 边界 / 反例

- 是**时点快照**，会话只增不减；引用时必须带日期，别当成恒定值（新的月/周会把它推高）。
- `164` 这个计数的命令尾部在切片里被截断（只保留了 `find .claude/projects -na…`），数字本身来自同一行输出；口径按「同上一个 `find -name '*.jsonl' | wc -l`」推断，复验时应重跑一次确认。
- 规模大不等于「必须抽样才能有结论」：小范围按键词命中（`rg -l` 先取文件清单）通常只有个位数文件，仍可逐个读证据段。
- 体量分布高度不均（167 KB → 21.8 MB），用「平均文件大小 × 文件数」估总量会失真；要估就读 `du`。

## 失败信号（未来命中即该想起本条）

- 一条 `grep -r` / `find` 递归扫描被 bash-guard 判「代价失控」，而你还在怀疑是守卫误判 —— 先看这里的量级。
- 计划「把所有会话读一遍再统计」，或直接把一份会话 jsonl 整份读进上下文。
