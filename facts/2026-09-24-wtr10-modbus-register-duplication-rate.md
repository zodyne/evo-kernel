---
id: wtr10-modbus-register-duplication-rate
type: fact
status: validated
scope: project:wtr10
domain: radar-signal
tags: [wtr10, modbus, 寄存器, 去重, 真机数据]
triggers:
  - "设计/审查 WTR10 Modbus 寄存器解码或去重逻辑"
  - "按『重复寄存器罕见』或『去重判据在本数据不会触发』做假设"
  - "真机解码统计里 dup_registers / dup_total_frac 偏高（失败信号）"
  - "文档断言某判据『在本数据上不会触发』，要在真机数据上复核"
  - "相邻帧寄存器值高度雷同，怀疑重复帧/去重失效（失败信号）"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:65149f3f-70e5-4a69-9be8-b0cfb5892785
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
---

# WTR10 真机寄存器重复率约 49%，L2 去重判据在 82.7% 帧上触发

## 主张

WTR10 真机 Modbus 数据里寄存器重复是**主导形态**而非边角异常：`run_real.py` 实测
`dup_registers: 208`、`dup_total_frac: 0.4929`；原型文档所述的 L2 去重判据在 **82.7% 的帧**上触发。
该发现被对抗式验证标为 HIGH —— 它推翻了原型 README 中「L2 去重判据在本数据上不会触发」的断言。
任何按「重复罕见 / 去重不会触发」设计的解码与退化判据都需要重新标定。

## 证据（本会话命令 ↔ 结果）

- `python3 run_real.py` → `dup_timestamp: 0   dup_registers: 208   dup_total_frac: 0.4928909952606635`。
- 对抗式验证子任务输出 → `CONFIRMED 15 | REJECTED 18`，其中
  `[0] HIGH / decode — README 断言 L2 去重判据「在本数据上不会触发」，实测在 82.7% 的帧上触发`。

## 边界 / 反例

- 两个数字口径不同：0.4929 是「重复寄存器项占比」，82.7% 是「触发去重判据的帧占比」，引用时别混。
- 样本为 `Modbus数据解析_20260924.xlsx`（Sheet `寄存器明细`）这一采集件；换设备/换导出工具需重测。
- 「不会触发」属可证伪的否定断言：必须用真实数据计数复核，不能只读文档。
