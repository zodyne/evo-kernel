---
id: adaptive-guard-must-survive-reset-recalibration
type: lesson
status: candidate
scope: global
domain: stateful-systems
tags: [adaptive-threshold, guard, reset, recalibration, silent-degradation, regression-test]
triggers:
  - "逐帧/逐窗自适应算出的安全守卫（限额、cap、relax 系数）在 reset()/恢复默认/再标定之后被静默拍平"
  - "守卫只在标定路径里算，reset()/set(参数) 只重置了阈值而没重算守卫（失败信号：守卫值等于出厂/烧录常量）"
  - "推荐配置/推荐版本在界面上一切换就退回保守或烧录默认，且没有任何报错"
  - "给带状态的自适应算法加 reset 或二次 calibrate 入口，要审所有需要重算的派生状态"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: test
source: session:f79edd26-a6fa-481c-8983-0b579151bd81
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
---

# 逐帧自适应守卫必须在 reset / set / 二次标定后重算，否则被静默压平

## 主张

凡是在标定过程中算出的逐帧自适应**守卫**（本轮是 keep_relax 的 KEEP 门逐帧 cap），都必须出现在每一个重置入口的重算清单里：`reset()`、`set(<参数>)`、二次 `calibrate()`。这些入口若只重置阈值/系数而漏掉守卫，守卫会退回烧录常量、没有任何报错，推荐配置被静默降级。验收手段是加一条「reset 之后断言守卫≠烧录常量」的回归测试——因为这条路径不抛异常、不打日志。

## 证据（本会话命令 ↔ 结果）

- 代码面审计缺口 G1：`[high] G1 reset() 把 keep_relax 的逐帧守卫拍成常量（推荐版 V3 也被静默降级） 位置: python/lib/filter_panel.py:287-292`。
- 回归测试先红：`27:FAIL: test_guard_survives_reset (python.test_viewer_dbf.KeepGuardTests.test_guard_survives_reset)` / `Ran 87 tests`。
- 探针打印出「守卫被拍平」的数值：`cap = 0.9205712662458163  base门槛 = 0.333477647908812  burned = 0.9205712662458163  keep_k = 0.6424822209501945`——reset 后 cap 精确等于 burned（0.9205712662458163），说明逐帧守卫丢失。
- 修复提交：`2d7de07 fix(adaptive): 守卫跨 reset/旋钮/二次标定存活 + 缺口台账 + 口径更正`，提交说明写明「三条把 keep_relax 逐帧守卫静默压平的路径：reset() 与 set("KEEP 门…」；修复后 `Ran 87 tests ... OK`。

## 边界 / 反例

- 本条不主张守卫该取什么值，只主张「所有重置入口都要重算派生守卫」。
- 静默性是本条的要点：没有异常、没有 warning，只有把守卫值打出来或加断言才能看见；只看测试全绿/界面能开不会暴露。
- 同类派生状态（归一化基准、预算余额、窗口统计缓存）若在 reset 时同样漏掉，风险相同；排查时应先列出「标定时算了什么、reset 时重置了什么」，再做差集。
