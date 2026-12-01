---
id: ccm-ddm-dense-detection-rect-window-vs-hann
type: lesson
status: candidate
scope: project:ccm_sim
domain: radar-simulation
tags: [ccm, ddm, rd-map, window, hann, rectangular, dense-target, detection]
triggers:
  - "在 ccm_ddm_sim 的 RD/检测链路里准备加 Hann 窗，或对比不同窗型"
  - "密集组检出数偏低、总检测数对不上，要排查窗函数影响（失败信号）"
  - "同一条检测链路做 Hann vs 矩形窗对照，准备按窗型下结论"
  - "看到密集组检出 21-22/26（Hann）与 26/26（矩形窗）的对照数字"
  - "把加窗当改善旁瓣/泄漏的默认手段，但验收指标是密集目标检出数"
created: 2026-09-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9f519245-57c3-44e4-83d6-692a29e61e62
last_verified: 2026-09-26
superseded_by: null
schema_version: 1
related: []
---

# ccm_ddm_sim 密集目标检出实测：矩形窗 26/26，Hann 窗只有 21-22/26

**主张**：在 ccm_ddm_sim 的密集目标检出实验里，同一条 RD 链路只切换窗型，矩形窗的密集组检出稳定在 26/26（总检测 33），Hann 窗只有 21/26、22/26（总检测 28、29）——评估密集目标检出时不要默认加 Hann 窗，先做窗型对照。

**证据（切片命令 ↔ 结果）**：
- 命令：`python3 - <<'EOF' 2>&1 | grep -v -i warn`，脚本 `import ccm_ddm_sim as s`，定义 `def rd_win(cfg, adc…`（切片在函数签名处截断），逐组打印 Hann窗/矩形窗 的检出统计。
- 结果（切片原文，按组）：
  - `3 Hann窗: 密集组 21/26, 总检测 28 | 矩形窗: 26/26, 总检测 33`
  - `4 Hann窗: 密集组 22/26, 总检测 29 | 矩形窗: 26/26, 总检测 33`
  - `5 Hann窗: 密集组 21/…`（切片在此截断，矩形窗一侧未显示）

**为什么 / 边界**：
- 脚本打印的两臂按窗型区分（Hann窗 / 矩形窗），但本条只记录「该实验里 Hann 窗检出更低」这一观测，不解释机理（主瓣展宽、相干增益损失、CFAR 阈值交互都可能有份）。
- Hann 窗在旁瓣抑制上通常有利；若验收指标是旁瓣/泄漏而不是密集目标检出数，本条不适用。
- 切片里的 heredoc 正文被截断，不能照抄重跑；复现需回 ccm_sim 仓库按同一检测链路重做 A/B。
- 这是单次仿真实验（第 3/4/5 组场景，第 5 组输出还被截断），样本有限。
