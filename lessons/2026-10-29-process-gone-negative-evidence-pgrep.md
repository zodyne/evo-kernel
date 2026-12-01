---
id: process-gone-negative-evidence-pgrep
type: lesson
status: candidate
scope: global
domain: process-management
tags: [pgrep, ps, process, verification, negative-evidence, macos]
triggers:
  - "停完服务后要在收尾报告里写『进程已全部退出』"
  - "收尾验证用了 ps aux，工具只回一行 Output too large / persisted-output（失败信号：等于没拿到证据）"
  - "ps -p <pid> 只打出表头、退出码 1，拿不准是进程没了还是命令写错"
  - "要证明某个按名字命名的守护进程当前不存在，手上没有可判读的输出"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:8ceb1bec-aa5b-48f4-bfdc-169fcb5afa39
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [drain-self-stop-liveness-verdict, launchctl-list-print-diagnose-job]
---

# 证明"进程已退出"用 `pgrep -fl <name>` 的 exit 1，别用 `ps aux`

## 主张

"某服务的进程已经没了"是一个**负结论**，取证要挑能给出可判读回执的命令：

- 按名字：`pgrep -fl <name>` → **退出码 1 且无输出 = 当前没有匹配进程**，可直接当负证据；
- 按已知 pid：`ps -o pid,ppid,etime,command -p <pid,...>` → 只打出表头 + 退出码 1，说明这些 pid 都不在了；
- **不要用 `ps aux` 收尾**：全机快照在本机是 170KB 级，会被工具截断成 `<persisted-output>` 落盘，
  模型只看到一行"Output too large"，等于没有证据。

## 为什么

`ps aux` 的"跑成功"和"看到结论"是两件事：输出超过工具上限后被挪到文件，返回体里没有进程列表，
于是"我查过 ps 了"变成一句无法复核的声明。而 `pgrep` 把答案压缩成一个退出码，0/1 本身就是结论；
按 pid 的 `ps -p` 则把"进程不存在"表达成"只有表头"，比全量列表可读得多。

## 证据（本会话命令 ↔ 结果）

- `ps aux` → `<persisted-output> Output too large (170.4KB). Full output saved to: /Users/zodyne/.claude/projects/...`
  （会话中连续两次，两次都没得到可判读的进程表）。
- `pgrep -fl hermes` → `✗ Exit code 1`（无任何行）；`pgrep -fl 'hermes|hermes-agent|hermes-acp'` → 同样 `Exit code 1`。
- `ps -o pid,ppid,etime,command -p 732,889,890` → `✗ Exit code 1`，输出只有表头 `PID  PPID  ELAPSED  COMMAND`
  ——这三个 pid 已不存在，但输出形态容易被误读成"命令没生效"。
- 同批次其它验证命令（`which hermes hermes-acp hermes-agent` → exit 1、`ls ~/Library/LaunchAgents` 无该 label）
  都是一行内可判读的结果，与 `ps aux` 形成对照。

## 边界 / 反例

- `pgrep -fl` 的 `-f` 匹配整条命令行：**exit 1 是强负证据，exit 0 不是强正证据**——命令行里含该串的包装 shell
  也会被命中，正命中要用 `ps -o comm= -p <pid>` 复核。
- 名字要写全：`hermes` 与 `hermes-agent` / `hermes-acp` 是不同入口，多入口时用 `'a|b|c'` 并列，别只查一个就宣布干净。
- "没有进程"不等于"服务已退役"：plist 还在（LaunchAgents）时下次仍会起来，进程验证只是三面验收中的一面。
- 反过来，`ps` 无匹配也不总是异常——有限轮次驱动器正常收工就是无进程（见 related 的 drain 条目），
  结论要结合"是否刚执行过停止动作"。

## 失败信号（未来命中即该想起本条）

- 报告里写"已确认无残留进程"，但唯一的依据是一条 `ps aux` 且返回 `<persisted-output>`。
- 反复跑 `ps aux` 想看某进程在不在，每次都只拿到一行截断提示。
- 把 `ps -p` 的"只有表头 + exit 1"当成命令写错，转而去改参数。
