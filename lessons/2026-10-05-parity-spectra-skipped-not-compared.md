---
id: parity-spectra-skipped-not-compared
type: lesson
status: candidate
scope: project:algommw-plus
domain: verification
tags: [parity, spectra, gate, skipped, algommw-plus, conformance-audit, 对拍]
triggers:
  - "审 algommw-plus 对拍结果 / gate.sh 的 6 项矩阵，准备统计通过项或写覆盖结论"
  - "parity 输出行里出现 spectra=skipped(attach!=ok)（失败信号：该配置的谱对拍没有真跑）"
  - "一次 parity 运行完整结束、带 legacy/native 耗时，准备把它算作全通道通过"
  - "验证 PLAN / ADR 里『0 差异字节』类验收声明，要判某个配置的谱到底比没比"
  - "要区分 parity 输出里 spectra=compared 与 spectra=skipped 的含义"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-26ec-7475-af70-3696e7f3c490
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [algommw-ddm-spectra-attach-misses-modulation, spectra-state-off-conflates-not-computed-with-not-selected]
---

# `spectra=compared` 才是谱比过；`spectra=skipped(...)` 的 parity 运行不能算谱对拍通过

**主张**：algommw-plus 的 `tools/parity/parity` 在结果行里自报 `spectra=` 状态：只有 `spectra=compared` 表示该配置的谱通道真做了比对；`spectra=skipped(attach!=ok)` 表示谱被跳过——即便这一行还打着 `frames=… reinits=… legacy=…s native=…s wall=…s`，看起来像一次完整成功的对拍。统计对拍覆盖率、核对 PLAN/ADR 的「0 差异字节 / 6 项矩阵」声明时，必须逐行看 `spectra=` 字段，不能把 skipped 的那项按通过计。

**为什么**：这条输出行同时带帧数、re-init 数和两侧耗时，形态上是一个成功完成的对拍；`skipped` 只藏在一个字段里，且不是错误、不会让命令失败，所以「跑完且没报错」与「谱比过了」在这里不等价。本项目恰恰有同族的状态混淆条目（`spectra-state-off-conflates-not-computed-with-not-selected`：状态字面量把「没算」报成「没选」），这条是同一个坑在 parity 输出层的实例。

**证据（本会话切片逐字）**：

- sr61 配置——真比了谱：
  `$ build/tools/parity/parity --legacy build/legacy/bind/libalgommw_bind.dylib --cfg build/parity/sr61.cfg --format s…`
  ↳ `parity  format=sr61  frames=24  reinits=1  spectra=compared  legacy=0.142s  native=0.142s  wall=1.9s   checkpoint …`
- afm761 配置——谱被跳过，但运行同样跑完：
  `$ build/tools/parity/parity --legacy build/legacy/bind/libalgommw_bind.dylib --cfg build/parity/afm761.cfg --format…`
  ↳ `parity  format=afm761  frames=24  reinits=1  spectra=skipped(attach!=ok)  legacy=1.558s  native=1.555s  wall=21.6s  che…`
- 落盘的历史日志里同一状态也在：
  `$ for f in build/parity/*.log; do echo "--- $f"; cat "$f"; done`
  ↳ `--- build/parity/afm761_capture.log parity  format=afm761  frames=1000  reinits=0  spectra=skipped(attach!=ok)  legacy=2…`

（三处输出按切片在 120 字处截断，以上为逐字内容。）

**边界 / 反例**：

- 本条只断言「怎么读这个输出字段」，不断言 `attach!=ok` 的根因——切片没有展开原因，已知的一种成因见 related 的 `algommw-ddm-spectra-attach-misses-modulation`（谱导出判定漏调制维度）。
- 不要反向过度推广成「afm761 没对拍」：skipped 只覆盖谱通道，frames/reinits 仍可能比过；正确表述是「afm761 这次没有谱对拍覆盖」。
- 如果某次运行连 `spectra=` 字段都不打印（输出格式变了），这条判据失效，需要回去读 runner 源码而不是沿用本条的读法。
- 用 `build/parity/*.log`（如 `afm761_capture.log`）当证据时同样适用：日志里的 `spectra=skipped(attach!=ok)` 不能作为谱对拍通过的凭据。

**失败信号（未来命中即该想起本条）**：

- 报告/摘要里写「双板 spectra 都对拍通过」或「6/6 项通过」，而其中 afm761 行是 `spectra=skipped(attach!=ok)`。
- 只看到 parity 跑完、有 legacy/native 耗时数字，就把该配置的全部通道记为已验证。
- 统计对拍覆盖项时没有把每行的 `spectra=` 值打印/列出，passed 计数里混进了 skipped。
