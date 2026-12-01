---
id: wide-rg-sweep-exclude-data-binaries
type: lesson
status: candidate
scope: global
domain: agent-tooling
tags: [rg, ripgrep, persisted-output, data-dir, search-scope, context-budget]
triggers:
  - "在含 data/、*.dat、*.jpg、*.pdf、*.bin 的仓库里用宽模式 rg 搜索（找符号、旧标签、引用）"
  - "rg 结果只剩 <persisted-output> Output too large (3.5MB)，实际命中没进上下文（失败信号）"
  - "要重命名/删除一个横跨代码、README、模板、生成文档的标识符，准备 `rg -n '<pattern>' .` 一把梭"
  - "全仓 rg 没有加 `| head`，也没有排除 data/、*.pdf、*.bin（失败信号：输出体积远超命中数）"
  - "搜索命令跑完只拿到转存路径，准备直接去读那个大文件而不是先收窄搜索面（失败信号）"
created: 2026-10-18
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ae011979-009b-4e91-ad79-3bf796ca0e35
last_verified: 2026-10-18
superseded_by: null
schema_version: 1
related: [python-print-whole-file-persisted-output, pi-bash-truncated-output-full-output-path, claude-code-tool-results-recover-from-disk]
---

# 全仓 rg 先排除 data/PDF/bin，别用裸 `.`

## 主张

在含 data/、PDF、bin 的仓库里做全仓 `rg`，先排除非源码面——`--glob '!data/**' --glob '!*.pdf' --glob '!*.bin'`——再跑；不要用裸 `.`。本会话宽模式 `rg` 已经产生过 3.5MB persisted-output，后续全仓搜索改用上述排除（并加 `| head -20`）——这是本会话实际采用的收窄形态。

## 为什么

`rg` 默认递归当前目录并读取所有未被 `.gitignore` 排除的文本文件；`data/` 里的采集文本、`docs/` 里的 PDF 抽取文本、以及大型二进制旁边的小文本都会进入候选。宽模式（例如把 `angle`、`测角`、`closed` 等词一起放进交替式）一旦命中量超过 harness 上限，工具只回一条转存路径，等于这次搜索没有可读结果。路径级排除把扫描面和噪声同时收窄；`| head -N` 是第二道保险，用来限制回传，但它不减少 `rg` 已经扫过的范围。

## 证据（本会话命令 ↔ 结果）

- 失败命令（切片原样，命令尾部被 150 字符截断，因此切片里看不到搜索根目录）：`cd /Users/zodyne/Dev/pcf_bundle_v2 && rg -n "angle_source|angle-source|ANGLE_SOURCE|closed_uv|Δuv|Δ角|duv|dang|az_closed|el_closed|az_fpga|el_fpga|angl…`
- 结果：`<persisted-output> Output too large (3.5MB). Full output saved to: /Users/zodyne/.claude/projects/-Users-zodyne-Dev-pcf-…`
- 仓库构成（同会话 `git ls-files` 结果）：`105 py  74 h  58 txt  38 md  35 json  31 tex  28 jpg  27 dat  25 png  15 sh`；另有 `docs/*.pdf`（如 `docs/beam_compare_report.pdf`、`docs/dbf_algorithm_design.pdf`、`docs/dbf_filter_report.pdf`）和 `libsuc221/libSPX_ALG.so`。数据/文档产物占比不低，全仓搜索很容易被它们放大。
- 后续全仓搜索的收窄形态（两条命令都出现）：`rg -n -- "--angle-source|测角来源|ANGLE_SOURCE" --glob '!data/**' --glob '!*.pdf' --glob '!*.bin' . | head -20` 与 `rg -n -g '!data/**' -g '!*.pdf' -g '!*.bin' -e '--angle-source' -e '测角来源' -e 'ANGLE_SOURCE' . | head -20`。排除项正对应本仓的数据目录、PDF 与二进制产物，且同时保留了 `| head -20`。

## 边界 / 反例

- 切片只能证明“宽模式 rg 产生了 3.5MB 转存”，不能证明第一条命令的搜索根就是 `.` 或 `data/`（路径被截断）；因此本条的可复用部分是“先收窄回传与扫描面”，不是“某一条 glob 一定治某一次超限”。
- `head` 只限制回传，不是正确性闸门：需要全量命中时改用 `rg -l` / `rg -c` 或分段读取，别把 `head` 后的 20 行当成全部。本条的主动作是路径排除，`head` 只是第二道保险。
- 排除规则要按仓库布局写：本仓数据在 `data/`，所以 `!data/**` 有效；数据若散落在根目录或别的目录，要补对应目录/扩展名，不能机械照抄。
- 不要为了躲输出把源码目录一起排掉。若确实要查 `data/` 里的内容，改为对具体文件/具体子目录定向搜索。
- 已经产生的 persisted 输出可以按 `claude-code-tool-results-recover-from-disk` 从磁盘取回，但那是补救；它仍然占一次工具调用与后续读取成本。
- 本条不主张“所有 rg 都要排除 data/”：只针对数据/文档产物被跟踪、且搜索目标是代码/文档符号的场景。

## 失败信号（未来命中即该想起本条）

- `rg` 的结果不是命中行，而是 `<persisted-output> Output too large …`。
- 宽模式搜索没有排除数据/产物目录，直接以 `.` 为搜索根。
- 仓库里 `git ls-files` 统计出的 `.dat/.jpg/.pdf/.bin` 数量与源码数量同一量级，却仍用 `.` 作为搜索根。
- 重跑同一条搜索仍然是同一个大输出，只是换了一个转存路径。
- 拿着转存路径准备整份读取，而不是先加结果上限/排除后重跑。
