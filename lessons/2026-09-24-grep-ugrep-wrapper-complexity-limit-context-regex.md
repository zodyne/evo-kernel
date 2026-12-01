---
id: grep-ugrep-wrapper-complexity-limit-context-regex
type: lesson
status: candidate
scope: global
domain: macos-tooling
tags: [grep, ugrep, regex, context-window, shell, forensics]
triggers:
  - "在本 harness 用 `grep -E -o '.{0,N}关键词.{0,M}'` 抓命中前后文"
  - "grep 命令零输出、rc 非零，报 `ugrep: error: … ___exceeds complexity limits`（失败信号）"
  - "把 `rg -o '.{N}pat.{M}'` 的上下文窗口写法照搬给裸 grep"
  - "过滤命令 stderr 被 2>/dev/null 吞掉，空 stdout 被当成『没有命中』（失败信号）"
  - "想在 macOS 本机区分裸 grep / /usr/bin/grep / rg 各自的正则方言"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e776faf6-6632-4b9c-9418-7a648ab32933
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [bsd-grep-empty-subexpression-hard-error, rg-o-window-search-in-jsonl-transcripts]
---

# 本 harness 的裸 `grep` 是 ugrep：有界重复的上下文窗口模式会报 `exceeds complexity limits`，零输出

**主张**：本机上裸 `grep` 是 ugrep 包装（报错前缀 `ugrep:` 即证，`command -v grep` 的解析不由它自己给出）。用 `grep -E -o '.{0,N}关键词.{0,M}'` 这类**含多个有界重复的上下文窗口模式**抓命中前后文时，ugrep 会直接报
`ugrep: error: error at position … \___exceeds complexity limits` 并退出，**stdout 一个命中都没有**。要抓上下文窗口就改用 `rg -a -o`（或 `/usr/bin/grep`，但在大二进制上会超时，见相关条目），不要在这个模式形状上继续调 grep。

**为什么**：错误文本走 stderr，stdout 是空的。命令一旦包在 `$( )`、管道或带 `2>/dev/null` 的取证链里，空 stdout 与「关键词不存在」的输出形态完全相同——这是又一次把工具报错读成否定证据的形态（同族：`bsd-grep-empty-subexpression-hard-error` 的 BSD grep 空分支）。而同一个模式在 rg / BSD grep 下能正常工作，所以「grep 跑不了是模式写错了」的直觉会把排查引向错方向。

**证据**（本会话切片，命令 ↔ 结果）：

- 失败命令（对 `~/.local/share/claude/versions/2.1.281` 做上下文窗口搜索）：
  `B=~/.local/share/claude/versions/2.1.281; strings -a "$B" 2>/dev/null | grep -i -o -E ".{0,160}claim.?credit.{0,200}" | head -20`
  ↳ `ugrep: error: error at position 121 ][\x80-\xbf]*){0,200}                      \___exceeds complexity limits`
  （错误原文把 `.{0,200}` 展开成了 `[\x80-\xbf]*){0,200}` 这类 UTF-8 字节类结构，position 121 是复杂度爆掉的点。）
- 同一个模式换成 rg 立即拿到真实命中：
  `cd ~ && command -v rg && rg -a -o -i '.{0,120}claim.?credit.{0,180}' ~/.local/share/claude/versions/2.1.281 | head -20`
  ↳ `/opt/homebrew/bin/rg  claim-credit   ob claimCreditsExhaustedNotice  "revoke":"action","design-login":"action",login:`

**边界 / 反例**：

- 本条只覆盖本 harness 本机的 ugrep 包装（切片里未跑 `grep --version` 核实具体实现）；换 shell / 换机器前需重测。
- 不是所有 `.{N}` 都会触发：切片只有这一条失败观测，ugrep 的复杂度阈值、哪些模式形状安全均未测定；不要外推成「ugrep 不支持有界重复」。
- 修复动作在本会话里是两个：换 `rg -a -o`（成功），或换绝对路径 `/usr/bin/grep`（下一个命令即 120s 超时被转入后台，见 `packed-js-binary-forensics-use-rg-a`）——「改用 /usr/bin/grep」不是无条件安全的替代。

**失败信号（未来命中即该想起本条）**：grep 零输出但目标里明明应有命中；命令带 `2>/dev/null` 且模式里有多个 `.{0,N}`；报错文本以 `ugrep:` 开头而你还以为在跑 BSD/GNU grep。
