---
id: packed-js-binary-forensics-use-rg-a
type: lesson
status: candidate
scope: global
domain: forensics
tags: [ripgrep, rg, binary, strings, claude-code, forensics]
triggers:
  - "对 ~/.local/share/claude/versions/<ver> 这类单文件打包 JS（体积巨大）做字符串取证"
  - "`strings -a 二进制 | grep 关键词` 命中的是一整行拼接字符串池、看不出结构（失败信号）"
  - "`/usr/bin/grep -o -E` 在大二进制上 120s 跑不完被转入后台（失败信号）"
  - "要确认二进制里某个 CLI 功能 / 横幅 / 动作名是否存在及上下文"
  - "打算用 strings + 多次 grep 逐层过滤来挖客户端内部标识"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e776faf6-6632-4b9c-9418-7a648ab32933
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [rg-o-window-search-in-jsonl-transcripts, grep-ugrep-wrapper-complexity-limit-context-regex, claude-code-workflow-subagent-internals]
---

# 打包 JS 二进制的字符串取证用 `rg -a -o`，不要 `strings | grep`、也不要 `/usr/bin/grep`

**主张**：对打包成单个大文件的 JS 二进制（本会话对象：`~/.local/share/claude/versions/2.1.281`）做「某功能/横幅/动作名在不在、上下文长什么样」的取证时，直接对它跑
`rg -a -o -i '.{0,N}关键词.{0,M}' <binary>`（`-a` 把二进制当文本，`-o` 只输出定长命中窗口）。
两条反路都在本会话实测踩掉：`strings -a "$B" | grep …` 的命中落在一整行被压缩拼接的字符串池里、没有可用结构；`/usr/bin/grep -o -E` 在同一个文件上 120s 内跑不完，被工具转后台。

**为什么**：minify 后的字符串是**按池拼接**的，`strings` 给出的「一行」可能包含几十个不相关的标识符，行级 grep 命中即噪声；而 rg 直接在原始字节上匹配，`-o` 把命中裁成定长窗口，输出体量与上下文都可控（与 `rg-o-window-search-in-jsonl-transcripts` 是同一手法用在二进制上）。裸 grep 在这台机器还会撞 ugrep 复杂度上限（见 `grep-ugrep-wrapper-complexity-limit-context-regex`）——三种 grep 形态里只有 rg 这一条在切片里成功。

**证据**（本会话切片，命令 ↔ 结果）：

- `strings | grep` 出噪声：`strings -a "$B" 2>/dev/null | grep -i -n "claim" | head -40`
  ↳ `171019:firstvideolightworldmediawhitecloseblackrightsmallbooksplacemusicfieldorderpointvalueleveltableboardhousegroupwor`
  换关键词同样：`strings -a "$B" … | grep -i "credit" | grep -v -i "accredit\|discredit\|creditor" | head -30`
  ↳ `gustomentemariofirmacostofichaplatahogarartesleyesaquelmuseobasespocosmitadcielochicomiedoganarsantoetapadebesplayaredes`
- `/usr/bin/grep` 超时：`… | /usr/bin/grep -i -o -E ".{0,150}claim.?credit.{0,200}" | head -20`
  ↳ `Command did not complete within its 120s timeout and was moved to the background (ID: beguqe4ik). Output is being writte…`
- rg 立即出真实标识符：`rg -a -o -i '.{0,60}claim-credit.{0,400}' "$B" | head -8`
  ↳ ` claim-credit   ut:"action","low-priority":"action","limit-reset":"action","claim-credit":"action",import:"action","moc`
  同法在后续挖出 `claimCreditsExhaustedNotice`、`One-time credit`、`claimPageLine`、`promoStartupSeenCount/promoStartupLoginsSeen/promoStartupConfig/promoStartupLoginEnded`、`cinder_cove` 等标识符。

**边界 / 反例**：

- rg 不是消噪保证：同一会话里 `rg -a -o -i '.{0,100}(gifted|one-time|…).{0,200}'` 命中过 `This operation requires a one-time password…` 这种与促销无关的文案（"one-time" 是通用词）。命中仍要按窗口上下文人工核对。
- 「rg 快 vs /usr/bin/grep 超时」是单次对照，未量化文件确切大小与其它版本表现；`ls -la` 只给了 `total 1237608`（切片未展开每文件尺寸）。
- 本会话未比较 `rg -a` 与 `strings` 全量提取再处理的成本；要全量字符串清单时 `strings` 仍有用途，本条反对的是把它当**检索**工具。
- 被测对象是 v2.1.281 的单文件打包产物（`~/.local/bin/claude` → `~/.local/share/claude/versions/2.1.281`）；换成多文件 / 未打包分发时不适用。

**失败信号（未来命中即该想起本条）**：`strings | grep` 的命中行长得像一坨没有空格的单词连写；grep 取证命令跑了一两分钟还没回来；挖客户端标识符的第一反应是「先 strings 再去重」。
