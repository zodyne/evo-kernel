---
id: ccm-0p4m-same-velocity-pair-two-detections
type: fact
status: validated
scope: project:ccm
domain: detection-regression
tags: [ccm, detection, dense-target, regression, live-scene]
triggers:
  - "给 ccm 检测链路设计近距/密集目标回归场景"
  - "两个目标相距 0.4 m 且同速，担心被合并成一个检测（失败信号：n=1）"
  - "需要一个可复现的检出数期望值写进断言"
  - "调 ccm 的子带/合成带宽参数后要核对近距分辨能力"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dfe37a56-d101-48fc-baf0-3e1e44228ba2
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: [ccm-ddm-dense-detection-rect-window-vs-hann, ccm-caso-default-dense-target-loss]
---

# 0.4 m 间距、同速的双目标在 ccm 现链路里给出 2 个检测

**主张**：用 `ccm.live.LiveScene` 构造两个相距 **0.4 m、同速（v≈0）** 的目标，走现处理链一帧得到 **n = 2** 个检测，其中一条为 `R = 29.973 m`、`v = +0.016 m/s`、`P = 0.0 dB`、`rg_bin = 30`、`sub_bin = 26`。这组数可以直接当近距同速双目标回归的期望值。

**为什么**：同速目标在慢时间（多普勒）维上不可分，0.4 m 间距又正好落在“粗距离门可能相同、细距离（子带合成）可分”的边界上，所以这是检验“能不能靠距离维分开”的最短用例。检测数从 2 掉到 1，就是双目标被合并/被 CASO 之类邻域门限吃掉的信号。

**边界**：切片只保留了探测脚本打印出的第 1 条检测字段，第 2 条的 `R`/`sub_bin`、以及两条与真值的对应关系都没有记录；因此本条只证明“该场景一帧检出 2 个”，**不能**据此断言 0.4 m 就是分辨极限（更近的间距没测过），也不能说明是哪一级（子带/合成带宽 vs 粗距离门）完成的分辨。

**证据（切片命令 ↔ 结果）**：
- `PYTHONPATH=/Users/zodyne/Dev/ccm python3 - <<'PY' … from ccm.live import LiveScene, SceneTarget …` → `== two targets 0.4 m apart, same velocity ==  v=+0  n=2  R=  29.973  v=  +0.016  P=   0.0 dB  rg_bin=30  sub_bin=26  band…`
- 同批探针的单目标对照（40 m）→ `v=+0: det R=29.973 band=1 sub_bin=26 peak_bin=26 margin=0.0dB  profile around peak (dB): -31.8 -28.2 -27.3 -30.9 -36.0`，说明 `sub_bin/peak_bin/margin` 这几个字段是该链路可直接打印的诊断量。
