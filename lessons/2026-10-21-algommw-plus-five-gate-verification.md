---
id: algommw-plus-five-gate-verification
type: lesson
status: candidate
scope: project:algommw-plus
domain: verification
tags: [algommw-plus, acceptance-gate, ctest, parity, naming, libm]
triggers:
  - "接手/审阅 algommw-plus，要判断 P0–P2.5 的完成度有哪些实跑证据"
  - "PLAN.md 或 handoff 说某阶段已完成，想用命令复核（失败信号：只读文档勾选就写结论）"
  - "准备在 algommw-plus 改 core/io/tools，commit 前不知道要跑哪几道门"
  - "只跑了 ctest 27/27 就准备写『全绿』（失败信号：naming/parity/libm 未跑）"
  - "要确认 algommw-plus 的 G3 对拍依赖哪个 legacy 产物"
created: 2026-10-21
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:53ca3450-ee54-4281-8ce9-a153b019c13b
last_verified: 2026-10-21
superseded_by: null
schema_version: 1
related: [mmw-cpp17-port-golden-equivalence, algommw-cmake-check-target-full-gate, acceptance-matrix-audit-by-gate-run-lines, parity-spectra-skipped-not-compared]
---

# algommw-plus 的完成度复核要跑五道独立门，不能用 ctest 全绿代替

## 主张

在 algommw-plus 里判「某阶段/某改动是否验收过」，至少要看五道彼此独立的门：
`ctest --test-dir build`（单测/集成）、`bash tools/naming_gate.sh`（G11 命名）、
`tools/parity/gate.sh`（G3 逐字节对拍）、`tools/check/check.sh`（G4/G6 帧 CRC 与性能）、
`tools/libm_gate.sh`（G1 数学库一致性）。2026-10-20 在 HEAD `5f2ebf4` 上这五道都实际跑出了结果；
其中 ctest 明确 `27/27`、check 明确 `G4: OK(1180,27879,2432)` / `chain=1.865 ms/frame`。
任何一道的绿色只覆盖它自己的不变量，不能拿 ctest 全绿代替对拍/命名/数学库结论。

## 为什么

这五道门检查的对象不同：ctest 跑的是 27 个测试目标，parity gate 把新 core 与
`build/legacy/bind/libalgommw_bind.dylib` 逐字节对拍，naming gate 只查命名规则，
check 跑 G4/G6 的帧 CRC 与每帧耗时，libm gate 查 `build/core/libcore.a` 是否引入
float libm / 限定数学调用。只跑 ctest 时，对拍是否覆盖、命名是否守规、数学库约束是否被破坏
都没有被观察到；反过来，parity 通过也不代表单测通过。旧仓 algommw 的聚合门是另一条
（CMake `CHECK_STEPS` 内含 pytest，见 related `algommw-cmake-check-target-full-gate`）；
algommw-plus 这次看到的是五条独立命令，不要混用。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- `$ ctest --test-dir build 2>&1 | tail -6`
  ↳ `Start 27: integration_doa_dml 27/27 Test #27: integration_doa_dml .............. Passed 0.01 sec 100% tests …`
- `$ bash tools/naming_gate.sh 2>&1 | tail -30; echo "rc=$?"`
  ↳ `[N1] TU 局部函数无 prv(static/匿名 ns) 0 [N2] typedef / typedef struct 0 [N3] 头 guard 与机械推导不符 …`
  （切片只保留前三项，均为 0；未看到最终汇总行。）
- `$ tools/parity/gate.sh 2>&1 | tail -16`
  ↳ `== G3 parity matrix (legacy=build/legacy/bind/libalgommw_bind.dylib) == sr61_capture …`
  （切片只保留矩阵头与首项，未展开 8 项结果。）
- `$ tools/check/check.sh 2>&1 | tail -8`
  ↳ `== G4/G6 (amw_check --check) == sr61_tdm G4: OK(1180,27879,2432) chain=1.865 ms/frame(≤2.5 判) wall=2.262s …`
- `$ tools/libm_gate.sh 2>&1 | tail -10; echo "rc=$?"`
  ↳ `== B. no float libm in build/core/libcore.a == none == C. no qualified math calls in core (libm.hpp excepted) == non…`
- HEAD 取自 `$ git log -1 --format='%h %ad %s' --date=iso` ↳ `5f2ebf4 2026-10-20 21:04:20 +0800 refactor: make capture ownership move-only …`

## 边界 / 反例

- 上面的数字是 2026-10-20 那次运行的快照，不是契约：测试项数、耗时、矩阵项都可能随仓库变化。
- 切片对 naming/parity/libm 的输出做了截断，不能据此断言「所有子项全过」；本条只断言「这五道门是本次实际跑过的独立验收面」。
- `tools/reuse_gate.sh` 本次只被 `cat` 阅读、没有执行，不计入这五道门。
- `naming_gate.sh` / `libm_gate.sh` 的命令末尾是 `| tail …; echo "rc=$?"`，`$?` 取的是 `tail` 的退出码而不是门本身的；不要把这两行的 `rc` 当成门禁结论。
- parity gate 依赖预构建的 `build/legacy/bind/libalgommw_bind.dylib`；清空 `build/` 后不能直接照跑，需先恢复 legacy 产物。
- 本条只给「跑哪几道门」，不判 P2.5 的模板边界/公共元数据是否收口；那要另读 PLAN 的 P2.5 卡片与对应产物。

## 失败信号（未来命中即该想起本条）

- 报告里写「algommw-plus 全绿 / 可以交付」，证据只有一行 ctest `100% tests passed`。
- 引用 PLAN/handoff 的阶段完成结论，却没有跑 naming/parity/check/libm 中任何一道。
- 在干净 checkout 上直接跑 parity gate，报找不到 `libalgommw_bind.dylib`，却以为是对拍失败。
- 把 `naming_gate.sh | tail` 后的 `rc=0` 当作命名门通过。
