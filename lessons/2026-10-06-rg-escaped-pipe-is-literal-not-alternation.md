---
id: rg-escaped-pipe-is-literal-not-alternation
type: lesson
status: candidate
scope: global
domain: shell
tags: [ripgrep, rg, regex, alternation, bre, escaped-pipe, doc-command]
triggers:
  - '把按 grep/BRE 习惯写的 `\|` 交替式搬进 rg 命令，或写进方案/文档当可执行命令'
  - 'rg ''A\|B'' 零命中且 exit=1，准备下『没有匹配 / 该写法在代码里不存在』的结论（失败信号）'
  - '文档/卡片里内嵌的可执行命令被当作证据引用，但没人按渲染出来的原样跑过'
  - '同一模式去掉反斜杠后命中数从 0 变成 N（失败信号：交替被 rg 当成字面竖线）'
  - '从 grep 迁移到 ripgrep，拿不准反斜杠转义在两边含义变了哪些'
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-00fb-7475-af70-3693d3f4d215
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [rg-literal-marker-needs-f-flag, bsd-grep-mixed-ere-bre-repetition-operand, gate-regex-matches-contiguous-glyphs-only]
---

# rg 里 `\|` 是字面竖线不是交替：按 grep BRE 习惯写会静默零命中

**主张**：ripgrep 默认正则引擎的交替是裸 `|`；`\|` 被解析为**字面竖线字符**（合法转义，不报解析错）。因此把 grep BRE 习惯的 `rg 'A\|B'` 原样执行会零命中、exit=1——与「代码里确实没有 A/B」的输出完全一样。写进文档/方案的可执行命令必须先按渲染出来的字面串在目标工具上跑一遍，否则这种假阴性会被当成结论引用。

**为什么**：grep 的 BASIC 正则里 `\|` 是交替；带着这个习惯写 rg 命令时，ripgrep 不报错而是把模式退化成「找含 `A|B` 这个字面串的行」。而 `rg` 的「无匹配」本来就用 exit=1 + 空输出表达，于是模式写错和事实为否在输出上不可分。

**证据（session:01a0b3e6 切片，命令 ↔ 结果）**：

- PLAN.md:64（M13 行「deg↔rad 表达式形态」）里打印的命令即带 `\|` 的形态：
  `rg 'M_PI\s*/\s*180\|180\.0\s*/\s*M_PI' core/src/dpu/doa/music.c`
- 按 PLAN 字面执行：`--- PLAN literal cmd on music.c --- exit=1`；对 `core/src` 全目录执行同一条字面命令：`rg 'M_PI\s*/\s*180\|180\.0\s*/\s*M_PI' core/src; echo "rg exit=$?"` → `rg exit=1`（零命中）。
- 把 `\|` 换成裸 `|` 后同一模式立刻有命中：
  `rg -n --no-heading 'M_PI\s*/\s*180|180\.0\s*/\s*M_PI' core/src | wc -l` → `19`
  （按文件：track:1 / dml:9 / beam:6 / dbscan:2 / mount:1）。
- 切片未显示任何 rg 解析报错——零命中只能从退出码与计数看出，不能从 stderr 看出。

**修法**：

- rg 交替一律写裸 `|`（`rg 'A|B'`）；模式含 `|` 又拿不准转义层数时，改用 `rg -e A -e B` 显式给多个模式。
- 命令进文档/卡片/PLAN 之前，按文档里**渲染出来的字符串**在目标工具上跑一次（本次正是靠这一步发现命令是坏的）。
- 确实要找「字面竖线」才写 `\|` 或 `-F 'A|B'`（见 `rg-literal-marker-needs-f-flag`）。

**边界 / 反例**：

- 反过来不成立：rg 零命中 + exit=1 也可能是真没匹配。本条不推翻「无匹配」结论，只要求先验证**模式本身**（例如换个已知存在的样本试跑，或对比裸 `|` 版本的命中数）。
- 跨引擎语义不同：`grep -E '\|'` 同样是字面竖线，`grep`（BRE）下 `\|` 才是交替；命令换工具搬用要按目标工具复核，别按来源工具的语义推断。
- 修好转义 ≠ 修好覆盖面：本会话里 PLAN 命令即使把 `\|` 改成 `|`，仍然漏掉 music.c 的写法（操作数之间插了类型转换），属于另一层假阴性，见 `gate-regex-matches-contiguous-glyphs-only`。

**失败信号（未来命中即该想起本条）**：

- 文档里内嵌的 rg 命令从未被原样执行过，首次执行就零命中。
- 同一模式在 grep 有命中、在 rg 零命中（或反之），第一反应怀疑数据而不是模式本身。
- `rg 'A\|B'` 与 `rg -e A -e B` 的命中数不一致。
