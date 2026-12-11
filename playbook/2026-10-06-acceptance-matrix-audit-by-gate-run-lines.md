---
id: acceptance-matrix-audit-by-gate-run-lines
type: lesson
status: validated
scope: global
domain: verification
tags: [conformance-audit, acceptance-gate, coverage-claim, algommw-plus, parity]
triggers:
  - "审文档里『验收矩阵 N 项 / N/N 全过』这类覆盖宣称（符合性走查、验收）"
  - "文档验收表的项数无法逐项对上闸门脚本里实际执行的行（失败信号）"
  - "要判某覆盖点位（中途 re-init、边界配置、双板组合）到底跑没跑"
  - "闸门脚本里列着 run 行，但文档只给了一个总数（失败信号）"
  - "产物 JSON/log 自报的 frames/reinits 与文档宣称的帧数或中途点不符"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e5-63d0-7475-af70-368ee78476fd
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [parity-spectra-skipped-not-compared, doc-self-hit-fakes-implementation-evidence, validation-params-readable-from-artifact, doc-number-reverify-after-clean-rebuild]
---

# 验收矩阵的覆盖判据是闸门脚本的执行行 + 该项产物自报字段，不是文档表格里的项数

## 主张

审「验收矩阵 N 项 / N/N 全过」这类覆盖宣称时，实际覆盖只能来自两处：①闸门脚本里的可执行行清单（`grep -n '^run ' <gate>.sh`，一行 `run` = 一项真跑过的配置、且带该项的参数），②每项自己的产物（JSON / 运行日志里自报的 `frames=` / `reinits=` 等字段）。文档表格里的项数、以及只在文档里出现的组合数，都不构成覆盖证据——**矩阵项数 = 执行行数，不是文档里写的数**。

## 为什么

闸门脚本是「实际执行了什么」的第一手清单：逐行列出就能和文档宣称的项数、组合点位对账；产物字段则是「这一项内部真发生了什么」的自报（跑了多少帧、有没有中途 re-init），两处配合才能判某项宣称是否落地。反过来，文档的验收表可以写「计划要覆盖」的点位，也可以把少量 run 总结成一个好看的总数——本会话里 ADR 的中途 re-init 行（`| G3 中途 re-init(sr61 @600/1200,afm761 @150/300,合成 @1…`）中的组合数 `12/24` 在全仓（排除 build/）唯一命中就是这份 ADR 自己，实现树里没有对应物。

## 证据（切片命令 ↔ 结果，逐字）

- 执行行清单：`$ grep -n '^run ' tools/parity/gate.sh` → `35:run sr61_capture      --cfg "$OUT/sr61.cfg"   --format sr61   --capture "$SR61_CAP" 36:run sr61_synth        --cfg "$…`（切片截断）；另一轮分树 grep 拿到第 37 行：`=== tests referencing reinit === tools/parity/gate.sh:37:run sr61_reinit       --cfg "$OUT/sr61.cfg"   --format sr61   -`——中途 re-init 的覆盖在闸门里就是这条 run 行。
- 产物自报：`$ for f in build/parity/*.json; do … python3 -c "…"` → `--- build/parity/afm761_capture.json {'frames': 1000, 'reinits': 0} --- build/parity/afm761_reinit.json {'frames': 300, …`；`$ cat build/parity/sr61_capture.log` → `parity  format=sr61  frames=1200  reinits=0  spectra=compared  legacy=2.198s  native=2.175s  wa…`。
- 文档侧：PLAN.md 验收表 `| G0 | ctest **24/24** | | G3 | 6/6 项 **0 差异字节、0 状态码不一致**（sr61 1200 帧 + afm761 1000 帧 …`；`$ rg -n '12/24' --glob '!build/**' .` → 唯一命中 `./docs/adr/0001-freeze-layout-not-api.md:43:…`。
- 审计结论（末条 assistant，逐字）：`Verdict: **confirmed** (I could not refute it — severity `major` stands).`，其第一条反驳即 `1. **Third `run` line?** `grep -n '^run ' tools/parity/gate.sh``——即「是否还有第三条 run 行」正是用执行行清单去证伪的。

## 反例 / 边界

- 闸门若用循环/矩阵驱动（run 行只有一条，组合由外层 `for` 或配置目录生成），数 run 行会低估覆盖——此时判据换成产物文件个数与每个产物里的配置字段。
- `run` 行存在也不等于该项跑成：要看产物字段——`reinits=0` 的一行不能算「中途 re-init 覆盖」；同一行内部的状态语义（如 `spectra=compared` vs `spectra=skipped`）见 related 的 `parity-spectra-skipped-not-compared`。
- 产物可能是旧一轮运行的遗留：先核对 build/ 产物 mtime 再采信（见 related 的 `doc-number-reverify-after-clean-rebuild`），否则「跑过」的归因不成立。
- 本条只管「矩阵有几项、实际跑的是哪几项」；「文档树的 grep 命中不算实现证据」这一点另见 `doc-self-hit-fakes-implementation-evidence`。
