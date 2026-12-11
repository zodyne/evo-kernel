---
id: matlab-pcode-equivalence-via-mat-probe-roundtrip
type: playbook
status: validated
scope: global
domain: matlab-porting
tags: [matlab, pcode, scipy, savemat, 对拍, 真值, pytest, 探针]
triggers:
  - "要把只有 P-code 的 MATLAB 处理链重写成 Python，源码不可读、只能黑盒对拍"
  - "只能在一台远端 Windows 机上跑 MATLAB R2022b 取真值，本地是 macOS"
  - "移植后对拍结果对不上，但不知道是哪个分支/阈值/flag 组合的语义不同"
  - "需要把 MATLAB 真值固化成能进 pytest 的回归夹具"
  - "远端 MATLAB 的 stdout 里读不到可靠数值（乱码或只有告警）"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5e35-73b6-b1a4-41748dc4fceb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [loadmat-simplify-cells-before-declaring-empty, unverified-input-shape-explicit-optin-warning]
---

# P-code 链路的等价性只能靠「.m 探针 → 远端 MATLAB → .mat 回传 → 本地逐格计数」闭环，收敛后固化成夹具

## 主张

目标 MATLAB 是 P-code（源码不可读）时，别用「读 docstring / 猜公式 / 看 stdout」建立等价性，而是每一轮都跑同一圈：**写最小 `.m` 探针（放 `/tmp`）→ `scp` 到远端同一临时目录 → 远端 `matlab` 跑完把结果 `savemat` → `scp` 回本地 → `loadmat` 后按形状 / mask / 逐格残差输出「第 k 例 err N」**。用 err 计数最大的那个 case 决定下一轮探针写什么；收敛到全 0 后，把该轮 `.m` 与 `.mat` 固化进 `reference/probes/` 并补 pytest 用例。

## 为什么

P-code 没有任何可读实现，唯一真值来源是「让它自己算一遍」。而 stdout 不可靠（远端中文 Windows 的 cmd 输出是 GBK 乱码，见本次 `dir` 的 `������ C �еľ�û�б�ǩ`），所以数值必须走 `.mat` 文件通道；「跑通了 / 看着一样」也不构成判据，必须是可复核的整数计数（err 数、mask 命中数）。

## 证据（切片命令 ↔ 结果）

- 探针上传+远端执行：`scp /tmp/anti_agent_abs.m '<win-host>:C:/Users/lycan/AppData/Local/Temp/maw_adk_pi_20261202165010/anti_agent_abs.m' && ssh <win-host> 'matlab ...'`；同类命令在会话里对 `anti_agent_probe.m` / `_cfg.m` / `_parts.m` / `_mitig.m` / `_sweep{,2,3,4}.m` / `_windowsize.m` / `_intrp_length.m` 反复执行。
- 回传取真值：`scp '<win-host>:C:/.../anti_agent_cases.mat' /tmp/anti_agent_cases.mat && python3 -c "from scipy..."` → `(64, 24, 4)`；另有 `scp .../anti_agent_abs.mat /tmp/...`、`.../anti_agent_parts.mat`、`.../anti_agent_sweep.mat` 等同型命令。
- 逐 case 计数驱动下一轮：`python3 -c "... anti_interference ..."` → `1 0 2 46 3 106 4 0 5 56 6 72 7 0 8 0 9 0 10 0 11 154 12 0`；改完再跑同一统计 → `1 0 2 0 3 0 4 0 5 0 6 0 7 0`。单点对拍同样给整数：`err 0 mask 759 actual 759 vals 0`。
- 细化到单格：`python3 -c "... loadmat('/tmp/anti_agent_abs.mat') ... np.maximum(d['x'],d['y']) ..."` → `errors 0 []`；另一次输出 `changes [[55 41 7] [56 41 7] ...] pos [55 41 7]`，把差异定位到具体格子。
- 夹具固化：`cp /tmp/anti_agent_abs.mat /Users/zodyne/Dev/maw/maw_adk_python/reference/probes/anti_agent_abs_grid.mat`；`cp /tmp/anti_agent_parts.mat .../reference/probes/anti_agent_parts.mat && cp /tmp/anti_agent_locals_output.mat ...`；`mkdir -p .../reference/probes/anti_agent && cp /tmp/anti_agent_cfg.m ...`。
- 回归增长：`python3 -m pytest -q tests/test_anti.py` 从 `4 passed` → `9 passed` → `11 passed` → `14 passed` → `24 passed`（每轮新增 case 都钉在探针真值上）。

## 边界 / 反例

- 探针只覆盖你想到的分支：等价性结论的范围 = 探针覆盖范围，不能外推到别的输入长度 / flag 组合（因此对未覆盖形状应显式拒绝，见 related）。
- 探针 `.m` 应重新导出自己需要的中间量，而不是只 `disp` 一个标量——只回一个数，下一轮还得再跑一次远端 MATLAB（每轮都是 scp+启动 MATLAB 的往返成本）。
- 远端临时目录每轮复用同一个（本次 `...\Temp\maw_adk_pi_20261202165010`），文件名要与本地 `/tmp` 侧区分，否则回传时会覆盖掉本地旧结果。
- 本条不覆盖「P-code 调用本身报错」的排查；也不主张这套流程能证明数值逐位相等，只主张它能给出可复核的差异计数。
