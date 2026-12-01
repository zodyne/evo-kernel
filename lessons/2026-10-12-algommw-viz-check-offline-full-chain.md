---
id: algommw-viz-check-offline-full-chain
type: lesson
status: candidate
scope: project:algommw
domain: ci-cd
tags: [algommw, viz, check, regression, baseline, offline]
triggers:
  - "改完 algommw 处理链/参数，想不开 GUI 快速验收（失败信号：直接开工作台肉眼比）"
  - "要给 algommw 多块板（sr61/afm761）跑离线全链回归，不知道入口命令"
  - "脚本/CI 给 main.py --check 设超时，按 sr61 的耗时估（失败信号：afm761 超时）"
  - "看到 --check 输出『回归基线 ✓』，想知道它比的是什么"
  - "换板/加板后要确认处理链没退化，想找一条无 GUI 的端到端判据"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a1170f-46e1-737d-982c-a577248a1935
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [algommw-cmake-check-target-full-gate, algommw-viz-frame-pure-data-model]
---

# algommw 无 GUI 全链自检入口：python3 python/viz/main.py --check（逐板对回归基线）

## 主张

`python3 python/viz/main.py --check` 是 algommw 的离线端到端自检：逐板载入 profile、跑完整条处理链，并打印 `帧 N · 检测点 M · ours 航迹点 K(回归基线 ✓)`——即把全链输出与记录基线对账。改数据/参数/代码后先跑它，比开工作台肉眼比快得多也硬得多。注意两端耗时差：

| 板 | 输出 | real 耗时 |
|---|---|---|
| sr61 | 帧 1180 · 检测点 27879 · ours 航迹点 2432（回归基线 ✓） | 0m2.645s |
| afm761 | 帧 1000 · 检测点 24748 · ours 航迹点 991（回归基线 ✓） | 0m22.206s |

给 `--check` 设超时/编排 CI 时按 afm761 的约 22 s 估（sr61 只 2.6 s，按它估会超时）。

## 为什么

`--check` 走的是与 GUI 相同的链，但只用文本断言收口，所以能当回归门；两个板输出里帧数/检测点数/航迹点数三项正好覆盖链路的三个关键量级（采集→检测→跟踪），"回归基线 ✓"是链内对基线的对账标记。sr61 与 afm761 的耗时差约 8 倍（板/数据规模不同），不知道这点会把 afm761 当成挂死。

## 证据（会话切片，命令 ↔ 结果）

- `time python3 python/viz/main.py --check 2>&1 | tail -12` → `载入 profile: /Users/zodyne/Dev/algommw/profiles/sr61 / 帧 1180 · 检测点 27879 · ours 航迹点 2432(回归基线 ✓)  real 0m2.645s user 0m2.4…`。
- `time python3 python/viz/main.py --check --profile-dir profiles/afm761 2>&1 | tail -6` → `载入 profile: profiles/afm761 / 帧 1000 · 检测点 24748 · ours 航迹点 991(回归基线 ✓)  real 0m22.206s`。
- 入口用法（同一会话 `--help`）：`main.py [--capture-dir CAPTURE_DIR] [--profile-dir PROFILE_DIR] [--check] [--all] [--theme …]`，`main.py` 自述"本文件只做参数解析与分派"、是项目唯一入口（ADR 0007，脚本方式启动）。

## 边界 / 反例

- 基线存在哪、断言容差多少、"检测点"是 CFAR 检出还是别的口径，本次未取证；输出里的数字是当次实测值，换数据/换 HEAD 后要重跑再引用。
- `--check` 与 CMake 的聚合门（`CHECK_STEPS`，含 pytest，见 `algommw-cmake-check-target-full-gate`）是两条不同通道：前者是离线全链对基线，后者是构建+测试。搭 CI 时两条都要考虑。
- 帧数口径注意：sr61 报 1180 帧是 `usFrameIdx` 去重后的数（见 `usframeidx-duplicate-drops-frames`），不是文件里的 1200。
