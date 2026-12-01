---
id: contract-check-golden-dataset-anchor-after-reorg
type: lesson
status: candidate
scope: project:spc865
domain: testing
tags: [spc865, check, golden-dataset, contract, data-layout, entry-gate]
triggers:
  - "搬动/改名 SPC865 的 data/ 布局或采集数据目录之后做收尾验收"
  - "--check 报 MissingDataFileError: 契约黄金数据集缺失（失败信号）"
  - "pytest 全绿但没跑过入口自检，准备宣布重组/迁移完成（失败信号）"
  - "要证明契约抽查值仍锚在「暗箱角反」数据集，而不是被自动探测换成了别的批次"
  - "看到 KNOWN_DATASET_DIRS / find_default_dataset 按优先级选数据集"
created: 2026-10-14
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9e30478c-b500-4391-adb6-e1474c984972
last_verified: 2026-10-14
superseded_by: null
schema_version: 1
related: [spc865-full-suite-red-data-fixture-missing, hardcoded-data-dir-rot-fails-late, gui-entry-check-mode-headless-gate]
---

# SPC865 数据布局重组后必须重跑 --check：它是锚定黄金数据集的契约闸门

**主张**：SPC865 的 `--check` 无窗口自检是**数据锚定**的契约闸门——`run_check` 的流程是「扫描 → 算一帧三波束 → 断言契约 §0 抽查值」，而抽查值只对「暗箱角反」黄金数据集成立；默认数据集又是按 `KNOWN_DATASET_DIRS` 优先级自动探测的。因此搬动/改名数据目录后，即使 `pytest` 全绿也必须重跑 `--check`；黄金数据集不在预期落点时会 exit=1 并明确报 `MissingDataFileError: 契约黄金数据集缺失`，这是「契约值失去锚」的显式信号。

**为什么**：`pytest` 覆盖不到「抽查值对应的那份采集数据还在不在预期路径」；数据探测是优先级列表（暗箱角反排第一，因为契约 §0 的抽查值出自它），路径一变，检查的前提就变了。重组验收里 `--check` 是唯一能把「代码没改坏」和「契约锚点仍可达」一起证明的入口门禁。

**证据（切片命令 ↔ 结果）**：

- 代码自述：`rg -n -A 60 'def run_check' spc865/ui/app.py` → `def run_check(args: argparse.Namespace, *, out=None) -> int:` / 文档串 `"""无窗口自检：扫描 → 算一帧三波束 → 断言契约抽查值。返回进程退出码。"""`。
- 优先级注释：`rg -n -B3 -A 20 '^KNOWN_DATASET_DIRS' spc865/ui/app.py` → `#: 已知数据集目录，**按优先级**排列。暗箱角反排第一：契约 §0 的抽查值出自它，所以自动探测的默认落点必须先是它，否则 ``--check`` 会拿别…`（切片在此截断）。
- 通过态：`./spc865_ui.py --check` → `[check] 数据集 /Users/zodyne/Dev/SPC865/data · 78 个采集件 · 4120 帧`，随后逐帧校验输出。
- 失败态：`./spc865_ui.py --check; echo "=== exit=$? ==="` → `[check] 无法定位数据集: MissingDataFileError: 契约黄金数据集缺失: data/20251009_865单板暗箱角反AD数据采集（暗箱角反，抽查值的来源）` / `exit=1`。

**边界 / 反例**：

- 缺失时当前行为是**硬报错**（exit=1），不是静默换批次；但注释表明默认探测本身存在优先级回退面，所以不能把「没报错」直接当成「锚点是暗箱角反」——要确认它用的数据集名。
- 本条只覆盖 `--check` 这条入口；全量 `pytest` 红在数据盘点断言的场景见 related `spc865-full-suite-red-data-fixture-missing`，两者一个是入口契约、一个是测试夹具。
- 断言的是契约 §0 抽查值，不等于算法全量正确性；`--check` 绿不能替代完整回归。

**失败信号（未来命中即该想起本条）**：

- 数据目录重排后 `--check` 报 `MissingDataFileError: 契约黄金数据集缺失`。
- 收尾只跑了 `pytest`（甚至全绿）就准备宣布重组完成，没有 `--check` 的 exit=0 记录。
- `--check` 通过，但打印的数据集不是「暗箱角反」那一份。
