---
id: stage-diff-identity-means-flag-off
type: lesson
status: validated
scope: global
domain: matlab-python-migration
tags: [matlab, pcode, reference-data, config-flag, differential, preprocessing]
triggers:
  - "对 vendored 参考数据的逐阶段 .mat 做相邻阶段逐元素差分，得到『输出与输入完全相同』"
  - "准备据此写『这个阶段是空实现 / 没接入 / P-code 里没有这段』（失败信号：只看了差分没读该阶段的 0/1 开关字段）"
  - "MATLAB 参考链路里某阶段输出没变化，要判是算法缺失还是本轮配置关闭了它"
  - "读 00_config.mat 的阶段 cfg，核对 dc_rm_en / iq_en / clip_en 这类开关取值"
  - "想用单例参考数据的差分反推 P-code 阶段的检测门限或区间扩展参数"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23602-7edb-73b6-b1a4-41716b0ac253
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [matlab-source-config-vs-pcode-stage-config, reference-output-mat-single-zero-degenerate, matlab-pcode-equivalence-via-mat-probe-roundtrip]
---

# 阶段输出 == 输入只说明该配置下没开，不等于空实现：先读 cfg 开关字段再下结论

## 主张

拿参考数据的逐阶段快照做相邻阶段逐元素差分，得到「某阶段输出与输入完全相同」时，可证的只有**该阶段在本轮配置下没有改变任何元素**。不能由此推出「该阶段是空实现 / 没接入 / P-code 里没有这一段」。下结论前必须把该阶段的开关字段一并读出来：本次 `00_config.mat` 里预处理是 `dc_rm_en: 0`、RFFT 侧是 `iq_en: 0` / `clip_en: 0`，与「预处理阶段在这批 64×64×12 数据上没有改变元素」是一致的——恒等是**开关全关的预期结果**，不是缺实现的证据。

## 为什么

差分只观测到「值没变」，而值不变有两个成因：功能没实现，或功能实现了但被配置关掉。两者在下游完全同形：按前者下结论，会在移植时删掉一个真实存在的阶段，或把它的正确实现当成多余代码清掉。区分二者的成本极低——开关字段就在同一批 reference 文件里（`00_config.mat` 可读，能直接列出阶段级 struct 并取值），只是多打一行 `loadmat`。

## 证据

- `$ PYTHONDONTWRITEBYTECODE=1 python3 -c 'import scipy.io as s,glob,os; p=".../reference/3t4r"; [(print(os.path.basename(...'`
  → `00_config.mat [('pre_propcess_cfg', (1, 1), 'struct'), ('rfft_cfg', (1, 1), 'struct'), ('power_cfg', (1, 1), 'struct'), ...]`
  —— 配置件可读、阶段级 struct 能逐项列出（字段名本身就是拼错的 `pre_propcess_cfg`，按直觉写 `pre_process_cfg` 取不到）。
- `$ PYTHONDONTWRITEBYTECODE=1 python3 -c 'import scipy.io as s,numpy as n,os; p=".../reference/3t4r/"; cfg=s.loadmat(p+"0...'`
  → `PRE {'dc_rm_en': 0, 'chirp_num': 64, 'channel_num': 12, 'sample_num': 64} RFFT {'rfft_len': 64, 'iq_en': 0, 'clip_en': 0 ...}`
  —— 预处理的去直流/加窗/限幅开关全为 0。
- 同一会话的结论（该结论对应的差分命令未落在切片里，故本条 `verified_by` 记 human）：预处理阶段在当前配置下没有改变任何元素；抗干扰阶段把 **5 个连续复数采样点整体置零**。

## 边界

- 差分能确立的是**结构性事实**（某段样本被整体置零、某阶段恒等），不能反推 P-code 内部的检测门限、区间扩展长度，或「打开去直流之后」的实现公式；单例数据 + 公开配置都不构成「本次运行实际用了哪些参数」的证明。
- 开关为 0 只解释「为什么没变」；要证明该阶段真实现了什么，仍需可读源 `.m` 或 P-code 探针往返（见 related）。
- 这条判据本身可被证伪：取一份把 `dc_rm_en` / `iq_en` 置 1 的配置再落一次参考数据，若该阶段输出仍与输入恒等，则「恒等 = 开关关闭」的解释不成立。
