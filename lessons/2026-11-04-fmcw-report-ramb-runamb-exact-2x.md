---
id: fmcw-report-ramb-runamb-exact-2x
type: lesson
status: candidate
scope: global
domain: radar-dsp
tags: [fmcw, radar, ambiguity, kgm, report-consistency, derived-params]
triggers:
  - "写/审 FMCW 双帧解模糊报告，同时引用 R_amb（拍频 fs 周期）与 R_unamb（实采样不模糊距离）"
  - "R_amb 与 R_unamb 不是精确 2 倍（如 192.38 vs 96.00），怀疑是舍入误差（失败信号）"
  - "报告里 R_amb 用 Kmg、R_unamb 用 K，两处斜率口径不同源"
  - "改了 K/γ 定义后，报告里的联合 CRT 周期和派生距离没有跟着重算"
  - "要在 .tex 里 grep 旧值 192.38/219.86/1539，确认全部替换"
created: 2026-11-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6df003af-5899-4fb6-ae0a-a9239915fabb
last_verified: 2026-11-04
superseded_by: null
schema_version: 1
related: [radar-derived-param-mhz-hz-unit-slip]
---

# FMCW 报告里的 R_amb 与 R_unamb 必须精确 2 倍：差 0.2% 是 K/Kmg 混用

**主张**：同一份 FMCW 报告里，`R_amb = c·fs/(2·Kmg)` 与 `R_unamb = c·fs/(4·K)` 必须精确成 2 倍；若出现 192.38 vs 96.00 这种约 0.2% 的偏差，说明两处用了不同的斜率口径（Kmg vs K），不是舍入误差。

**为什么**：两个量都叫“最大不模糊距离”，但一个按拍频的 fs 周期（I/Q 口径），一个按实采样半周期；只要一个用 Kmg、一个用 K，`R_amb/2 = R_unamb` 这条恒等式就不成立。这个恒等式是免费的内部一致性检查：先算 `R_amb/2` 与 `R_unamb` 的差，不为 0 就先查斜率定义，而不是改数字去凑。口径一改，R_amb、R_unamb 与联合 CRT 周期是一组耦合值，只改一处会留下 1539 vs 1536 这类内部矛盾。

**证据（切片命令 ↔ 结果）**：

- 代码：`39:R_amb1 = c*fs/(2*Kmg1);`、`40:R_amb2 = c*fs/(2*Kmg2);`，注释写明 `拍频的 fs 周期（I/Q 口径）`。
- 报告原文：`联合 CRT 周期 1539\,m`；`拍频 fs 周期 $cf_s/(2K)$ & 192.38\,m & 219.86\,m`。
- 修正命令输出：`1539 -> 1536 4`、`192.38 -> 192.00 5`、`219.86 -> 219.43 5`、`27.48 -> 27.43 1`。
- 末条 assistant 的核对结论：`R_amb = c·fs/(2Kmg)` 而 `R_unamb = c·fs/(4K)` 不同源，两者不满足精确的 2 倍关系（192.38 vs 96.00）。

**边界 / 反例**：

- 2× 关系只在同一 `fs`、同一 K 定义下成立；两帧 K/B 不同时，不能拿帧1的 R_amb 与帧2的 R_unamb 直接比。
- 本条不主张 192.00/219.43/1536 是唯一正确值，只主张同一报告内必须同源并满足恒等式；换波形要按代码常量重算。
- 联合 CRT 周期还要与两帧 R_amb 的整数倍同时对上（本例 1536=192×8、219.43×7≈1536）；只改 R_amb 不改周期会留下内部矛盾。

**失败信号**：

- 报告里 `R_amb/2` 与 `R_unamb` 不相等，差值在 0.1%~1% 量级（像舍入，实则口径混用）。
- 改了 R_amb 后，联合 CRT 周期仍是旧值（如 1539），或 .tex 里还能 grep 到旧数字。
- 同一报告里“最大不模糊距离”出现两个互相矛盾的值，却没有标注各自口径。
