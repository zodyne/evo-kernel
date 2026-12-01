---
id: latex-seqsplit-tabular-cell-undefined
type: lesson
status: candidate
scope: global
domain: latex
tags: [xelatex, seqsplit, tabular, detokenize, 中文报告, figcheck]
triggers:
  - 'xelatex 编译日志报 Undefined control sequence，错误上下文是 <to be read again> \futurelet，并指到表格里的一行 l.NN'
  - '想在 LaTeX 表格单元格里排版长文件名/长路径（要等宽、可断行）'
  - '在 tabular 单元格里用了 \seqsplit{}，编译中断（失败信号）'
  - '中文规格书/报告里给路径类标识符定义等宽宏，纠结用 \seqsplit 还是自定义 \texttt{\detokenize{}}'
  - '编译失败想定位是哪个宏坏了，但日志只给 \futurelet 和行号、不直接点名宏（失败信号）'
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9d325679-c33f-4086-bc2e-de72dad013dc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [latex-tabularx-conversion-must-flip-end-tag, latex-detokenize-unusable-in-section-titles, generated-tex-lint-gate-tab-swallows-macro]
---

# 表格单元格里的 `\seqsplit{}` 让 xelatex 编译中断：长路径改用自定义 `\code{}` 宏

## 主张

xelatex 编译中断时，若日志把错误上下文指到表格单元格里的 `\seqsplit{...}` 行，把该单元格的 `\seqsplit{}` 从表格里替换掉即可让编译推进，只剩 overfull box 等版面告警。该文档里长路径的既定等宽写法是自定义宏 `\code{}` = `\texttt{\detokenize{#1}}`；表格里排长文件路径不要用 `\seqsplit{}`。

## 为什么

`\seqsplit` 是独立宏包提供的命令，在 ctex/xelatex 的表格环境里使用时会让编译停在那一行；而错误上下文 `<to be read again> \futurelet` 不点名具体宏，只给行号，靠肉眼从长表格里找坏宏很慢。自定义的 `\code{}` 宏（`\texttt{\detokenize{#1}}`）在同一位置工作正常：这一步在本会话里改完即编译通过，是成本最低的修复路径。

## 证据（本会话命令 ↔ 结果）

- `latex-figure-check.sh --render docs/SPC865_RADAR_SPEC.tex` → `✗ Exit code 1 == compiling SPC865_RADAR_SPEC (xelatex, 2 passes) ==  !! [1] Undefined control sequence — bad macro/icon na…`（同轮还出现过 `!! [21] Missing character (renders BLANK — often CJK …)`）。
- `rg -n -C 3 'math mode|Missing character|seqsplit|SPC865_RADAR_SPEC.tex' docs/SPC865_RADAR_SPEC.log` → `1325-<to be read again>` / `1326-                   \futurelet` / `1327:l.55 C & \seqsplit{docs/SPC865_DATA_FORENSICS.md}`。
- 同文件里长路径的既定等宽宏定义：`rg -n '\\seqsplit|\\code' docs/SPC865_RADAR_SPEC.tex` → `21:\newcommand{\code}[1]{\texttt{\detokenize{#1}}}` / `22:\newcommand{\src}[1]{\textsuperscript{\scriptsize[\code{#1}]}}`。
- 把 `\seqsplit{docs/...}` 从表格里替换掉后，`latex-figure-check.sh --render docs/SPC865_RADAR_SPEC.tex` 输出只剩 `== overfull boxes > 15pt (layout overflow — text may spill) ==`，不再有 control sequence / missing character 类错误。

## 边界 / 反例

- 切片只显示错误上下文落在 `\seqsplit` 那一行与「替换后编译推进」，**没有**证明 `\seqsplit` 未定义还是在表格里不适用；本条记录的是「症状行 → 可用修复」这条路径，不是机制定论。
- 若文档导言区确实加载了 seqsplit 宏包且正文（非表格）里用得好，不必急着全局替换；先按日志行号定位是不是表格单元格。
- `\code{}` 是本文档自定义宏，别的文档不一定有；移植时要么复制宏定义，要么直接用 `\texttt{\detokenize{...}}`。
- 换成 `\code{}` 后 overfull box 仍在（长路径在窄列里放不下），需要配合缩路径/调列宽，别把「编译通过」当排版完成。

## 失败信号（未来命中即该想起本条）

- 日志里有 `l.NN ... & \seqsplit{...}` 且编译 exit 非 0。
- 修完一个 `Undefined control sequence` 又冒出别的宏错误，但每次都停在表格的同一批长路径单元格。
