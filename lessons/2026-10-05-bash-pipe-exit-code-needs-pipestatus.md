---
id: bash-pipe-exit-code-needs-pipestatus
type: lesson
status: candidate
scope: global
domain: shell
tags: [bash, pipe, exit-code, pipestatus, pipefail]
triggers:
  - "`cmd 2>&1 | head/tail; echo $?` 打印 EXIT=0，但 stderr 里明明有报错（失败信号）"
  - "在管道里包了 head/tail/grep 之后想按退出码判断上游命令成败"
  - "harness 只回传整条管道的一个退出码，要区分上游失败"
  - "给 shell 脚本/自检命令加固错误处理（set -o pipefail / PIPESTATUS）"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b474-8207-71e5-a2e6-3b8569b3ae56
last_verified: 2026-09-18
superseded_by: null
schema_version: 1
related: [macos-no-timeout-command, diff-in-and-chain-exit-1-masks-success]
---

# 管道后的 `$?` 是末端命令的退出码：上游失败会被打印成 EXIT=0，要用 `${PIPESTATUS[0]}`

## 主张
`cmd 2>&1 | head -N; echo "EXIT=$?"` 里的 `$?` 取的是**管道最后一段**（head/tail/grep）的退出码，不是上游命令的。上游命令根本没找到或失败时，退出码仍可能是 0，把失败读成成功。要取上游退出码必须用 `${PIPESTATUS[0]}`（bash 专有），或在脚本里 `set -o pipefail` 让整条管道反映上游失败。

## 为什么
管道各段是并发启动的独立进程，`$?` 只等最后一个进程；head/tail 截断数据或正常结束都可能返回 0。而审计/自检类命令几乎总是配 `| head` / `| tail` 看摘要，恰好是最需要退出码判成败的场景——此时退出码最不可信。

## 证据（本会话命令 ↔ 结果）
- `timeout 300 evo reflect 2>&1 | head -120; echo "EXIT=$?"` → 输出 `/bin/bash: timeout: command not found EXIT=0`：上游命令根本不存在（应 127），`$?` 却是 0。
- 同样口径再跑 `timeout 300 evo doctor 2>&1 | tail -50; echo "EXIT=$?"` → 同样 `command not found EXIT=0`。
- 同一会话改用 `evo reflect 2>&1 | head -140; echo "EXIT=${PIPESTATUS[0]}"` → 能拿到上游真实退出码（不再被末端遮盖）。

## 边界 / 反例
- `PIPESTATUS` 只在 bash 有效；zsh 用 `$pipestatus`，POSIX sh 没有。跨 shell 的脚本用 `set -o pipefail` 更稳（但 pipefail 只给整条管道一个值，拿不到分段值）。
- `${PIPESTATUS[@]}` 反映“最近一条管道”，必须在管道之后第一时间读取；中间再跑别的命令就会被覆盖。
- 如果 `| head` 的截断本身就是预期行为（不关心上游是否失败），可以不处理；但要知道 EXIT=0 在这里不代表上游成功。

## 失败信号（未来命中即该想起本条）
- stderr 有 `command not found` / 报错，输出为空或异常，退出码却是 0。
- 命令文本里同时出现 `| head` / `| tail` / `| grep` 与 `echo "EXIT=$?"`。
