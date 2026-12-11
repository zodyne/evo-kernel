---
id: pcode-internal-trace-capture-via-conditional-breakpoint
type: playbook
status: validated
scope: global
domain: matlab-porting
tags: [matlab, pcode, breakpoint, trace, savemat, 对拍, 隔离目录]
triggers:
  - "只有 P-code 的 MATLAB 函数，要拿它每级真实入参 / 内部 cfg 开关（stage_id、scale_data、*_en）而原 ADK 目录不能改"
  - "I/O 黑盒探针对拍反复对不上，怀疑是某个分支 / 缩放配置在起作用，但看不到函数内部"
  - "要在只读或不可污染的 ADK 安装目录上做观测（隔离临时目录 + 副本 + 条件断点）"
  - "远端 MATLAB 只回一个标量不够用，想把命中点的一批变量一次 savemat 回传"
  - "回传 .mat 里 trace 字段长度为 0 或全是默认值（失败信号：断点条件没命中，被误读成『这段没执行』）"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23675-5f8d-73b6-b1a4-417a4a9dcfe5
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip, loadmat-simplify-cells-before-declaring-empty, trace-one-frame-scratchpad-probe]
---

# P-code 的内部量用「隔离目录 + 条件断点 + savemat trace」抓，比只做 I/O 黑盒反推快一个量级

## 主张

P-code 不可读时，别满足于「喂输入、看输出」的黑盒探针：在**隔离开的临时目录**里跑观测脚本，对目标调用点设**条件断点**，命中时把要看的变量（入参、stage 号、cfg 开关）追加进一个 trace 容器，跑完 `savemat` 回传，本地 `loadmat` 直接读。这样拿到的不是猜出来的公式，而是字面值——本次 `data1_in_cmp=(256000-128000j)`、`cfg_param.fft_cordic_en=1`、`maw_fft_bufly` 20 条记录都来自这条通道，并且当场变成了 Python 侧的建模输入与对拍向量；原 ADK 目录没有被写。

## 为什么

I/O 探针只能反推「大概是哪个分支 / 哪个缩放」，每一轮都要猜-试-再跑；内部量（`stage_id`、`scale_data`、`fft_cordic_en`、每级 `data1_in_cmp`）是定点链里最容易猜错的位，直接读出来后假设就变成事实。而把探针放在独立临时目录，是为了让「观测脚本 + 副本」与原 ADK 隔离：可以随便加断点/加打印，不怕污染只有 P-code 的安装目录，也不改变被测件的发布形态。

## 证据（切片命令 ↔ 结果，逐字）

- 观测脚本上传到隔离目录：`scp -q maw_adk_python/reference/probes/fft_goal_capture.m maw_adk_python/reference/probes/fft_goal_debug_capture.m '<win-host>:C:/Users/lycan/AppData/Local/Temp/fft_goal_probe_20261202/...'`；确认产物落地：`ssh <win-host> 'dir C:\Users\lycan\AppData\Local\Temp\fft_goal_probe_20261202\fft_goal_captur*'`。
- 抓调用现场（workspace）：回传 `fft_goal_captured_workspace.mat` 后 `loadmat` 直接打出
  `{'cfg_param': {'fft_cordic_en': 1, 'fft_scale_data': array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0], dtype=object), 'doa_abs_en': ...}`。
- 抓内部 trace：`loadmat('.../fft_goal_core.mat', simplify_cells=True)` → `traces dict_keys(['maw_fft_bufly', 'maw_pip_cordic_int'])   maw_fft_bufly length 20`，单条为
  `{'bf_id': 0, 'cfg_param': {...}, 'data1_in_cmp': (256000-128000j), 'data2_in_cmp': 0, 'scale_data': 0, 'stage_id': 0, 'stage...}`。
- 抓到的值当场复用：紧随其后的 CORDIC 探针 case 就是
  `{'x': 256000, 'y': -128000, 'z': 0, 'it': 0, 'a': 219848, 'b': -109924, 'outz': 0, 'error': array([], dtype='<U1')}` —— 与 trace 里的 `data1_in_cmp` 同值。
- 原 ADK 未被写：整段会话的「写/改文件」清单只有 `maw_adk_python/maw_adk_py/fft.py`、`maw_adk_python/tests/test_fft.py` 和 `maw_adk_python/reference/probes/*.m`；末条 assistant 自述「通过隔离目录 `fft_goal_probe_20261202` 内的条件断点捕获实际参数；原 ADK 未修改」。

## 边界 / 反例

- 条件断点只命中你写的条件，**没命中不等于那段没执行**：trace 容器为空/长度为 0 时先怀疑条件，别据此写「这个分支没走」。
- 切片**没有保留 capture `.m` 的源码**，断点条件的具体写法不可复核；可复核的只有「探针在隔离目录跑 → 回传 .mat 里确实有内部 trace 与 cfg 字面值」。末条 assistant 的「条件断点」是自述，不是切片里的命令回显。
- trace 容器会改副本的内存/时序（长数组尤其），只用来取语义、不用来量性能；副本必须与生产版本同源，否则抓到的是另一份实现。
- 本条不管外层闭环的成本（写 `.m` → `scp` → 远端 matlab → `savemat` → `loadmat` → 固化夹具），那部分见 related `matlab-pcode-equivalence-via-mat-probe-roundtrip`。
- `.mat` 里的 struct/cell 要用 `simplify_cells=True` 读，否则字段读出来是 `[]`（见 related `loadmat-simplify-cells-before-declaring-empty`）。
