---
id: mixed-population-median-gate-adapts-wrong-class
type: lesson
status: candidate
scope: global
domain: adaptive-decision
tags: [adaptive-threshold, median, mad, class-mixture, domain-shift, feedback]
triggers:
  - "给混合点云/检测流用 median + k·MAD 自适应 KEEP 门限"
  - "自适应门限跟着总体中心走，但总体多数其实是要拒的点（失败信号）"
  - "同一组烧录阈值跨场景放行率从几个百分点漂到几十个百分点"
  - "在线 EM 也使用中位数，想把它直接套到分类门限上"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:c8e572fd-09e9-47a8-8253-ebadf4fab8db
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [online-em-threshold-median-mstep-avoids-feedback]
---
注入对账：无注入，本会话无需裁决。

# 混合总体上的 median/MAD 门限会跟错类别：不要把它当成目标类自适应

## 主张

对 KEEP 门限直接在混合点总体上取 `median + k·MAD`，并不能保证门限跟随目标类；如果总体多数是应拒点，median/MAD 估到的是拒绝类的中心。应先证明统计量对应目标类别，或改用显式条件化判决/只对受控背景子集更新。不要因为同一组固定阈值跨场景放行率变化大，就直接用混合总体的稳健统计量追平移。

## 为什么

稳健统计量只降低离群点影响，不会解决类别混合。会话中旧的 `--adapt-gate / --adapt-keep / --adapt-relax` 用 median + k·MAD 或放行比例追阈值；文档明确指出该统计量跟的是“总体中心”，而总体多数是要拒的点，后来收敛路径删除了这套“门限套门限”方案，改为条件化 MLP 加在线 EM。固定门限在六个仓内场景的 KEEP 放行率实测为 3.0%–37.5%，相差 12 倍；这说明场景漂移存在，但不证明混合总体中心就是应追踪的量。

## 证据

- 切片第 546 行：`median + k·MAD` 追到“总体中心”，而总体多数是要拒的点。
- 切片第 590 行：同一组烧录常量跨六个场景，KEEP 放行率 `3.0%` 到 `37.5%`，差 12 倍。
- 切片第 1072 行：`τ_flat` 按放行比例自适应“实测有益”，而 `τ_s` 的 `median + k·MAD` 自适应“有害”；第 1704 行的提交结果为删除门限套门限、默认走自适应判决。

## 边界 / 反例

- 这不是“median 永远错误”：同一会话的在线 EM 对背景误差 ε 取中位数，是为避免判决放行的右尾污染背景统计，见 `online-em-threshold-median-mstep-avoids-feedback`。本条针对的是把混合总体 median/MAD 直接当 KEEP 类门限。
- 若已证明总体是单一目标类，或统计量只从经过可靠筛选的背景/目标子集更新，结论不适用；仍需在独立场景上验证。

## 失败信号

- 门限跟着全体点的中位数变化，但没有说明更新样本的类别含义。
- 调整后总体 KEEP 率看似稳定，却没有目标召回与非目标放行的分解。
- 把“跨场景放行率相差很大”直接当成“median/MAD 自适应一定能修好”。
