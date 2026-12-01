---
id: diff-full-file-rewrite-check-crlf
type: lesson
status: candidate
scope: global
domain: shell
tags: [diff, crlf, line-endings, file-compare, matlab]
triggers:
  - "diff -u 两份脚本/变体，hunk 头是 `@@ -1,N +1,M @@` 且几乎每一行都带 -/+（失败信号：把整文件判成重写）"
  - "对比 MATLAB .m 或来自 Windows / 旧编辑器的文本文件，想知道真实差异有多少行"
  - "`file *.m` 报 `with CRLF line terminators` 或 `with CRLF, LF line terminators`"
  - "同一族脚本只差几行参数，diff 却显示整份文件全变、体积大到读不完"
  - "准备按 diff 结果做参数化重构/合并，怕把行尾差异当成逻辑改动"
created: 2026-11-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:5be19f9a-598d-4024-b6f9-13dbbeb127da
last_verified: 2026-11-04
superseded_by: null
schema_version: 1
related: [diff-in-and-chain-exit-1-masks-success]
---

# diff 整文件全变时先查行尾：`--strip-trailing-cr` 把 500 行假差异压回 98 行

**主张**：`diff -u` 打出 `@@ -1,499 +1,512 @@` 且每一行都是删除+新增时，先别下「文件被整体重写」的结论——先查行尾。本例 `Range_PRFCCMDDMMIMO.m` 是 CRLF、`Range_250m_0p2m.m` 是 LF，原始 diff 把 499/512 行全判为改动；加 `--strip-trailing-cr` 重跑后只剩 **98 行**，真实差异只是参数块、`fast_FFT_num` 拆成两帧、搜索窗 `R_max` 等少数几处。

**为什么**：diff 按行比较，行尾的 `CR` 属于行内容。CRLF 与 LF 混用时每一行都不相等，于是整份文件落进同一个 hunk。这会把「改了几个参数」误判成「重写」，直接推高阅读成本，也容易让人放弃逐行核对、转而凭猜测定结论。

**证据（切片命令 ↔ 结果）**：
- `file *.m` → `Range_PRFCCMDDMMIMO.m: Unicode text, UTF-8 text, with CRLF line terminators`；`res_two_target.m: ... with CRLF, LF line terminators`（同一文件混合行尾）；其余为纯 UTF-8。
- 未处理行尾：`diff -u Range_PRFCCMDDMMIMO.m Range_250m_0p2m.m | head -160` → `@@ -1,499 +1,512 @@`，随后整段每行都带 `-`/`+`。
- 加参数重跑：`diff -u --strip-trailing-cr ... | wc -l` → `98`；hunk 变成 `@@ -98,7 +113,7 @@`（`fast_FFT_num`→`fast_FFT_num2`）、`@@ -112,7 +127,7 @@`（`R_max` 600→250）等可读的真实改动。

**边界 / 反例**：
- `--strip-trailing-cr` 只忽略行尾 CR；BOM、行尾空格、tab/空格混用仍会产生假差异，需另行处理。
- 行尾可能是混合的（本例 `res_two_target.m` 同时有 CRLF 和 LF），不能只查第一份文件。
- 压缩后的 diff 仍要抽查语义改动是否符合预期；「行数变少」不等于「差异已核对完」。
- `file` 在 macOS 上对无 CRLF 的文件只写 `Unicode text, UTF-8 text`，判据是看有没有 `with CRLF` 字样，而不是看有没有 `UTF-8`。

**失败信号**：两份只差参数的脚本，diff 却是「全删全增」；或按这个 diff 得出「两套脚本是两份独立实现、没有复用关系」的结论。
