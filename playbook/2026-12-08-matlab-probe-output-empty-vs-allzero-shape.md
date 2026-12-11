---
id: matlab-probe-output-empty-vs-allzero-shape
type: lesson
status: validated
scope: global
domain: matlab-python-interop
tags: [matlab, scipy, loadmat, fixture, shape, dtype, 对拍]
triggers:
  - "逐例读取 MATLAB 探针导出的 outputs，判断某个 case 是没跑、还是结果就是 0"
  - "空结果在 .mat 里是 uint8 (0,0)，全零结果是 uint8 (2,3)，用 `not out.any()` 判空会把两者混在一起（失败信号）"
  - "同一 .mat 里各 case 的 dtype 混着 int32 / uint8，直接 np.array(outputs) 后类型被统一或退化成 object（失败信号）"
  - "对拍脚本按『值全 0』过滤 case，把合法的零输出当成缺失（失败信号）"
  - "写 MATLAB 探针把每例结果塞进 cell/数组，读回时不知道空 case 该占位还是丢弃"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23679-8769-73b6-b1a4-4181081b8ee6
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [oracle-diff-must-assert-shape-not-just-maxdiff, reference-output-mat-single-zero-degenerate, loadmat-simplify-cells-before-declaring-empty]
---

# 逐例读 MATLAB 探针输出：空 case 与全零 case 只能靠 shape/size 区分，不能靠「值是不是 0」

## 主张

MATLAB 探针把每例结果存进 cell/数组再 `loadmat` 回来时，**空结果**和**数值为 0 的结果**在值上无法区分，必须逐 case 打印 `dtype + shape` 并按 `size == 0` 判空。同一份结果文件里各 case 的 dtype 还会在 `int32` / `uint8` 之间混排，不能假定统一类型再整体 `np.array(...)`。

## 为什么

- `not out.any()`、`np.count_nonzero(out) == 0` 对 `uint8 (0,0)` 和 `uint8 (2,3)` 全 0 **同时为真**：把前者当「缺失」会误报 case 没跑；把后者当「缺失」会丢掉合法的零功率输出。
- 反过来，若把 `(0,0)` 直接参与和真值的减法/比较，广播可能让它「静默通过」或抛 `operands could not be broadcast`，两种都不指向真实原因。
- 逐例 `np.array(outputs)` 遇到 `int32 (2,3)` + `uint8 (0,0)` 混排时，要么把空 case 提升成奇怪的 0 维对象，要么整体退化成 `object`/`float64`，原始 dtype 契约丢失。

## 证据（切片命令 ↔ 结果）

- `$ python3 -c "from scipy.io import loadmat; d=loadmat('.../power_agent_edges.mat'); [(print(i+1,v.dtype,...` →
  `1 int32 (2, 3) 279110 2 int32 (2, 3) 163883 3 uint8 (0, 0) - 4 uint8 (2, 3) 0 5 uint8 (0, 0) - 6 uint8 (0, 0) - 7 int32 ...`
  —— 同一文件内：正常结果 `int32 (2,3)`、空结果 `uint8 (0,0)`（首元素打印为 `-`）、全零结果 `uint8 (2,3)` 首元素 `0`。
- 同轮另有读取：`$ python3 -c "... loadmat('.../power_agent_edges.mat',simplify_cells=True) ..."`
  → `1 out [[279110 117054 329759] [117618 261451 361859]] err [] ...`——每例还带 `err` 字段；`err []` 只说明该例探针没捕获到异常，并不说明该例一定产出了非空数组，不能拿它替代 `size` 判空。
- 前一轮 `power_agent_probes.mat` 逐例打印为 `1 [] [] 2 [] [] ... 14 [[0 0]] ...`，说明 cell 里空占位与有值 case 是交错出现的，case 序号必须按原下标保留。

## 修法

1. 读回后先跑一遍 `for i, o in enumerate(outputs): print(i, o.dtype, o.shape)`，把 `(0,0)` 与 `(2,3)` 分开。
2. 判空用 `o.size == 0`；判「全零」用 `o.size > 0 and not o.any()`，两者不要合并。
3. 每例的 dtype/shape 记进对账输出（如 `case k dtype shape err`），不要只打印第一个非零值。

## 边界 / 反例

- `uint8 (2,3)` 全 0 也可能是探针**预分配未写入**的占位（本会话切片无法区分「合法零输出」与「预分配」）；看到全 0 时还要结合该 case 的输入是否有能量，以及 `err` 是否为空来判断，不能一律当真值。
- 本条不主张「空结果一律要返回 0」——那属于被测函数的语义（见 `maw-power-stage-reduction-semantics`），本条只讲读探针结果时怎么区分空与零。
- 纯数值数组不受 `simplify_cells` 影响；本条的 `dtype/shape` 判据对两种读法都适用。
