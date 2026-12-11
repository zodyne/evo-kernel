---
id: clang-replay-gcc-werror-stringop-overflow-unknown-option
type: lesson
status: validated
scope: global
domain: c-embedded
tags: [clang, gcc, warning-flags, replay, compile-db]
triggers:
  - "用 clang 复放 GCC 生成的 compile_commands，日志里出现 warning: unknown warning option '-Werror=stringop-overflow'"
  - "clang 复放输出里成片 unknown warning option，准备据此判编译失败或代码有缺陷（失败信号）"
  - "同一 TU 在 GCC 下零告警、换 clang 后刷 warning，需要分清哪些是真诊断"
  - "要给 clang 复放管道过滤 GCC 专有的 -Werror= 旗标"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23554-dfe1-70a5-aa8a-8e4dbe57244a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [compile-db-directory-points-to-stale-checkout]
---

# `-Werror=stringop-overflow` 是 GCC 专有旗标：clang 复放时只报 unknown warning option，不是诊断

## 主张（一句话）

从 GCC 编译库复放命令行到 clang 时，`-Werror=stringop-overflow` 这样的 GCC 专有 `-Werror=` 选项在 clang 里只产生 `warning: unknown warning option '-Werror=stringop-overflow'; did you mean '-Werror=shift-overflow'?`，它既不是代码诊断，本次也没有阻断解析（带该警告的 probe 仍产出了宏实参结果）；统计 clang 复放结果时必须把这条当噪声排除，否则会把「旗标不认识」混进「代码有问题」。

## 为什么

`-Werror=<name>` 的语义是「把名为 `<name>` 的警告升级为错误」，clang 不认识这个名字时走的是 unknown-warning-option 通道，提示的是「这个开关我不认」，与源文件内容无关。GCC 的 `stringop-overflow` 属于 GCC 特有的中端检查，clang 没有对应组；复放管道直接继承 GCC 命令行就会在每个 TU 上重复这条噪声。判读时的正确切分是：unknown warning option 归「旗标需要映射/剥离」，真正的 `warning:`/`error:` 且带源码位置的才归代码。

## 证据（切片命令 ↔ 结果，逐字；长输出有截断）

- 单个 probe 的请求侧输出开头即是该警告：
  `python3 -c '... probe-v2/a53-00006-0.request.json ...'`
  ↳ `warning: unknown warning option '-Werror=stringop-overflow'; did you mean '-Werror=shift-overflow'? [-Wunknown-warning-o…`
- 汇总 review 条目时同一警告再次出现（说明不是单次偶发）：
  ↳ `150819 repo:examples/track_algorithm/dml_2d_search.c warning: unknown warning option '-Werror=stringop-overflow'; did yo…`
- 同一轮复放的退出码分布：`compiler exit Counter({'0': 73, 'no command': 23, '1': 4})`；该警告所在的 `a53-00006` probe 随后仍产出 `macro-arg.result.json`（含宏展开位置），可见这条警告没有阻断这一次解析。

## 反例 / 边界

- 若命令行另带全局 `-Werror`，unknown-warning-option 会被升级成错误并改变退出码；此时仍应先剥离/映射 GCC 专有旗标，再判断代码是否真的编不过（切片里没有出现这种组合，别把本条外推成「带 -Werror 也一定没事」）。
- 本条只覆盖 `-Werror=stringop-overflow` 这一个观测到的选项；其他 GCC 专有 `-Werror=` 是否同样只警告，需逐个复放确认。
- 4 条 exit 1 的成因切片未给出，不能归因于这条警告，也不能排除。
