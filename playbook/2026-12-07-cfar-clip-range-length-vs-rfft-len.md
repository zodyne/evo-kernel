---
id: cfar-clip-range-length-vs-rfft-len
type: lesson
status: validated
scope: project:maw
domain: matlab-porting
tags: [cfar, nci, 裁剪, 距离维, matlab-porting, rfft, 对拍]
triggers:
  - "移植 CFAR 到 Python，上游 NCI 输出的距离维被裁剪（rfft_clip_len < rfft_len）"
  - "CFAR 在未裁剪样本上全对，换成真实裁剪 NCI 后整段数值对不上（失败信号：形状或逐列值系统性偏移）"
  - "要决定 rdm_filter / acc_col / 参考窗这些距离向数组该按哪个长度建"
  - "参考窗右边界越界，想用取模回卷糊过去"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5ee5-73b6-b1a4-41763f6e520e
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, unverified-input-shape-explicit-optin-warning]
---

# 裁剪距离维是 CFAR 里的一等参数：距离向数组用 clip 长度，门限分段仍用 rfft_len

## 主张

把 CFAR 从 MATLAB 移植到 Python 时，若上游 NCI 输出在距离维被裁剪（`rfft_clip_len < rfft_len`），
必须把这两个长度分开用：

- **按距离单元建的数组**——参考/杂波图 `rdm_filter`、距离向累加列 `acc_col`——长度取 `rfft_clip_len`；
- **按距离门分段标定的门限**——仍按未裁剪的 `rfft_len` 计算。

两个口径混用（例如距离向数组也按 `rfft_len` 建）时，裁剪样本上的输出与 MATLAB 真值整段偏移，
且不会报错——只是数值慢慢对不上。

## 为什么

裁剪只发生在"输出/存储的距离单元数"这一层：`rdm_filter`/`acc_col` 是在裁剪后的单元上逐单元累积的，
多出来的单元没有数据；而门限是按距离门（range gate）分段给的，分段表的长度锚在 FFT 全长上。
所以两者不是同一个量，用同一个长度必然有一侧错位。

## 边界 / 反例

- 只影响距离维；多普勒维长度不受裁剪影响。
- 裁剪样本的真值必须由 MATLAB 侧对**同一裁剪输入**重跑导出（本例写了专用的 `cfar_goal_nci_clip.m`），
  不能拿未裁剪真值截几列来比。
- 参考窗左边界按 `idx_comp` 回卷，右边界按裁剪长度回卷；配置的窗本身越界应当显式报错，
  用取模回卷会把越界配置静默变成"看起来正常"的结果。
- 本文只覆盖实测的裁剪样本（输出 490 行 / 106 行两档）；未裁剪路径是否同规则未单独验证。

## 证据（切片命令 ↔ 结果）

- 裁剪真值导出：`scp .../cfar_goal_nci_clip.m <win-host>:C:/Users/lycan/AppData/Local/Temp/cfar_goal_nci_clip.m && ssh ...`（同型命令连跑 4 次，覆盖不同模式）；
  `python3 -c "... whosmat('reference/probes/nci_goal_clip_output.mat')"` → `[('lengths', (1, 4), 'double'), ('out', (4, 3), 'cell'), ('errors', (4, 3), 'cell')]`。
- 修复后逐例对拍（形状 + 最大绝对差）：
  `clip8_mode1 shapes (490, 9) (490, 9) max 2.842170943040401e-14`、
  `clip8_mode2 shapes (106, 9) (106, 9) max 2.842170943040401e-14`（其余 mode 同型）。
- 回归：`python3 -m pytest -q tests/test_cfar.py` → `... 59 passed in 0.34s`；
  连同 pipeline：`tests/test_cfar.py tests/test_pipeline.py` → `62 passed in 1.03s`。
- 末条 assistant 的落地描述与本主张一致：`rdm_filter` 和 `acc_col` 的距离维使用 `rfft_clip_len`；距离门限分段仍按 `rfft_len` 计算。
