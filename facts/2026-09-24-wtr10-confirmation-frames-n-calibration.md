---
id: wtr10-confirmation-frames-n-calibration
type: fact
status: validated
scope: project:wtr10
domain: radar-signal
tags: [wtr10, 确认帧数, 候选判决, 参数标定, 切换次数]
triggers:
  - "WTR10 离散型分类下确认帧数 N 该取多少"
  - "候选输出切换次数偏多或锁错值，怀疑 N 太小（失败信号）"
  - "连续型输出走直通时调 N 没有效果"
  - "要复现或引用 WTR10 的 N-切换次数标定曲线"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:65149f3f-70e5-4a69-9be8-b0cfb5892785
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [two-state-candidate-decision-not-tracking]
---

# WTR10 确认帧数 N 标定：8~15 把切换从 5 次压到 1 次、正确率 58.4%→93%+

## 主张

WTR10 离散型分类下，确认帧数 N 的实测标定曲线为：
`N=2→27 次切换，N=3→13，N=5→5(58.4%)，N=8→1(93.0%)，N=15→1(96.3%)，N=30→0`；
README 据此建议**本设备取 8~15**。连续型输出走直通，N 不起作用。

## 证据（本会话命令 ↔ 结果）

- `python3 run_real.py` 报告 §7「参数敏感性：确认帧数 N（在离散型分类下，连续型走直通、N 不起作用）」。
- 写入 README 后的 grep 复核：`60:| 本算法 · 离散型分类（merge_gap=0） | **5** | 58.4% | 1.0 cm |`、
  `69:| **N 的标定曲线**（在离散型分类下，连续型走直通、N 不起作用）`。
- N 曲线原句（README 第 70 行）：`N=2→27 次切换，N=3→13，N=5→5(58.4%)，N=8→1(93.0%)，N=15→1(96.3%)，N=30→0。本设备建议 **8~15**。`

## 边界 / 反例

- 标定针对本设备/本采集件；换设备或换数据分布要重标。
- N 只作用于「离散型分类」路径；连续型直通路径上调 N 看不到变化（不是 bug）。
- N=2/3 时切换次数可达两位数（27/13），别把它当省延迟的默认值。
