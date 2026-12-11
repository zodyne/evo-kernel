---
id: matlab-probe-int-dtype-breaks-complex-arith
type: lesson
status: validated
scope: global
domain: matlab-python-migration
tags: [matlab, scipy, savemat, dtype, int64, probe, oracle-error]
triggers:
  - "MATLAB 探针报 `Error using *` / `Error using .*` `Complex integer arithmetic is not supported`，整轮结果全空"
  - "loadmat 读 MATLAB 的 00_config.mat 再 savemat 送去远端探针，远端一个 case 都算不出来（main [] / shape (0,)）"
  - "准备改 Python 侧算法，因为 MATLAB 探针回的是空结果（失败信号：没先查送进 MATLAB 的输入 dtype）"
  - "给 MATLAB 探针传 struct 配置，字段从 .mat 原样搬过来（max_obj_num / tx_num / vfft_len 这类整数项）"
  - "同一份 .mat 配置在两次 loadmat 里 dtype 不一样（int64 vs float64），不知道该信哪个"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5f39-73b6-b1a4-417922d0d96f
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [matlab-oracle-error-pivot-to-saved-capture, matlab-pcode-equivalence-via-mat-probe-roundtrip, matlab-source-config-vs-pcode-stage-config]
---

# 送到 MATLAB 的 .mat 配置字段若是 int64，MATLAB 的复数运算直接抛错，探针整轮全空

## 主张

用 scipy 把 MATLAB 的 `00_config.mat` 原样搬成探针输入再 `savemat` 出去时，`max_obj_num` / `tx_num` / `rx_num` / `sva_en` / `vfft_len` / `fft3d_len` 这些字段会以 **int64** 落地；MATLAB 拿到整数 class 的配置后一旦做 `*` / `.*` 复数运算，就抛 `Error using * Complex integer arithmetic is not supported.`，探针整轮返回 `main []`、`shape (0,)` —— 看起来像"这批 case 全没算出来"，实际算法一行没错。动作是：**先把送进 MATLAB 的数值字段转成 double（`.astype(float)` / `float(...)`）再 savemat**，不是改 Python 的移植实现。

## 为什么

MATLAB 的算术受 class 约束：`complex * int64` 不是隐式提升，而是硬报错；错误发生在被测函数内部，所以探针的 `try/catch` 只拿到一条 error 字符串 + 空 `main`，与你写的 Python 实现毫无关系。而 scipy 的 `loadmat` / `savemat` 忠实保留 class，不会替你转 double——MATLAB 自己存出来的整数类字段会一路原样回到 MATLAB。这条错误一旦被读成"实现不一致"，就会去改本来正确的算法（同类误判的代价见 related 的 oracle-error 条）。

## 证据（切片命令 ↔ 结果）

- 探针侧报错（同一探针，两轮）：`$ … python3 -c 'import scipy.io as s,numpy as np;p=s.loadmat("tests/doa_goal_probe_out.mat",simplify_cells=True…`
  → `0 real error Error using * Complex integer arithmetic is not supported. shape (0,) main [] last [] 1 fixed0 error Error …`
  另一轮同样位置：→ `0 real error Error using .* Complex integer arithmetic is not supported. shape (0,) main []`
- 送进去的配置 dtype（整数类）：`$ … p="reference/7t16r/";c=l(p+"00_config.mat"…`
  → `max_obj_num int64 tx_num int64 rx_num int64 sva_en int64 vfft_len int64 vfft_radix3 int64 fft3d_len int64 fft4d_len int6…`
- 同一路径转成 double 后再读：`$ … p="reference/7t16r/00_config.mat"; a=s.loadmat(p,simplify_cell…`
  → `max_obj_num float64 tx_num float64 rx_num float64 sva_en float64 vfft_len float64 vfft_radix3 float64 fft3d_len float64…`
- 换 double 配置重跑探针：`$ … scp -q reference/7t16r/00_config.mat <win-host>:doa_goal_config.mat && scp -q tests/doa_goal_probe.m 19…`
  →（仅 `[Warning: Name is nonexistent or not a directory: C:\Users\lycan\Downloads\cvx-w64\cvx\builtins]`）
- 同一轮回读结果：`$ … python3 -c 'import scipy.io as s,numpy as np;p=s.loadmat("tests/doa_goal_probe_out.mat",simplify_cells=True…`
  → `0 real error [] shape (23,) main [  1.  +0.j  92.  +0.j 152.96+0.j  27.41+0.j   5.  +0.j   1.  +0.j   46.  +0.j -26.  +0…`
  ——`error []` 且拿到 23 列非空结果，同一探针不再报 integer arithmetic。

## 边界 / 反例

- 严格说本轮不止改了一处：探针 `.m` 同时也被重新 `scp`（`scp -q tests/doa_goal_probe.m <win-host>:`），没有单变量对照。归因依据是错误文本本身指名 integer arithmetic，且转 double 后该错误再未出现。
- 同一路径 `reference/7t16r/00_config.mat` 在会话里先后被读成 int64 与 float64 两种 dtype，说明该文件被 savemat 重写过。复现/取证时要按"送到远端那一刻"的 dtype 判，不要按仓库里现在这份文件的 dtype 判。
- 同轮还出现过 `Unable to perform assignment because the left and right sides have a different number of elements.`——它与 dtype 问题同时出现，本次未能定位该条的独立成因，不要用本条去解释它。
- 本条不主张"所有 MATLAB 报错都源于输入 dtype"；只主张这类 `Complex integer arithmetic` 报错要先查 class，而不是查算法。
