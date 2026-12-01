---
id: markdown-table-pipe-regex-false-positive
type: lesson
status: candidate
scope: global
domain: documentation
tags: [markdown, table, regex, validation, documentation]
triggers:
  - "写完/改完含大量表格的 Markdown 规格文档，准备检查表格列数有没有被 pipe 撑坏"
  - "用 grep/rg 正则找 Markdown 行内 code 里的竖线，命中行看起来却是正常表格行（失败信号）"
  - "表格渲染列数错位/多一列，但源文件每行都像正常的竖线分隔行"
  - "要给 Markdown 表格做机械完整性校验（表头与每行列数对齐）"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd8eaae9-6e4c-46f2-bd90-40ab490ef27c
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [markdown-table-version-diff-by-awk-range-extract, backtick-in-double-quoted-grep-pattern-breaks-shell]
---

# 别用「反引号之间含竖线」的正则校验 Markdown 表格

**主张**：正则 `` `[^`]*\|[^`]*` `` 在 Markdown 表格行里会跨两个行内 code span 匹配，把单元格分隔符 `|` 误报成 code span 内的 pipe。校验表格完整性应按表格块逐行解析：以未转义的 `|` 分列，与表头单元格数比较；本会话这样检查 36 个表格块，`bad 0`。

**为什么**：表格行常写成 ``| 参数 `T_timing` | 37.86 µs | C | `t_idle + t_ramp` |``。正则从 `T_timing` 的结束反引号开始，`[^`]*` 吃掉 ` | 37.86 µs | C | `，再匹配到 `t_idle` 前的反引号——匹配段跨了三个单元格，却被当成“code span 内含 pipe”。这会制造假阳性，掩盖真正的列数问题。

**证据（本会话命令 ↔ 结果）**
- `rg -n '`[^`]*\|[^`]*`' docs/SPC865_SIGNAL_PROCESSING_SPEC.md` → 命中 ``125:| 标称 chirp 周期 `T_timing` | 37.86 µs | C | `t_idle + t_ramp` |``（以及 143 行同类表格行）。
- 按表格块解析的 Python 检查 → `table blocks 36 bad 0`；收尾复跑仍是 `table blocks 36 bad 0`。

**边界 / 反例**
- 如果 code span 里真的写了 `|`，Markdown 需要转义为 `\|`；按 `|` 切分时要跳过 `\|`，否则会把转义 pipe 当列分隔符。
- 本条针对表格行内多个 code span 的场景；普通正文里的 `` `a|b` `` 用该正则仍可命中，但不要拿它当表格完整性判据。
- `bad 0` 只证明列数一致，不证明表格内容/表头语义正确。

**失败信号**
- 正则报告“code span 含 pipe”的行，肉眼看起来是正常表格行。
- 修完“pipe”后表格渲染列数仍然不对，或根本没有渲染问题。
- 表格检查脚本只做 `grep` 计数，不比较每行与表头的列数。
