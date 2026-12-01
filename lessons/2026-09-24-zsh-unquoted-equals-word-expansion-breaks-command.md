---
id: zsh-unquoted-equals-word-expansion-breaks-command
type: lesson
status: candidate
scope: global
domain: shell
tags: [zsh, equals-expansion, echo, macos, exit-code, eval]
triggers:
  - "在 zsh 的复合命令里写 `echo ===` 之类的裸分隔符"
  - "报 `(eval):N: == not found` 且命令 exit 1（失败信号）"
  - "`;` 串联的测试/提取命令莫名没跑到后面几步"
  - "从 bash 习惯搬来的 `===` 提示行在 macOS 默认 shell 下失效"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:62610bf5-8c58-4780-bd2a-576e9e1f5360
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [2026-07-27-zsh-unquoted-glob-arg-no-matches]
---

# zsh 下裸 `... === ...` 会让整条命令 exit 1：`(eval):N: == not found`

**主张**：zsh 会对未加引号的 `=word` 做 `=cmd` 路径展开。命令里出现裸的 `echo ===` 这类词时，
zsh 报 `(eval):N: == not found` 并 exit 1，`;` 链后面的命令全部不执行。
本会话两次踩中：一次让 tmux 颜色测试整段没跑，一次让含 `echo ===` 的 strings 提取失败。

## 证据（2026-09-24 本会话，命令 ↔ 结果）

- 第一条复合命令（tmux 测试会话，命令外层的分隔/提示里带裸 `=`）
  → `✗ Exit code 1 (eval):3: == not found`，测试没跑起来；重跑后 tmux 会话正常拉起 Claude Code 界面。
- `B=~/.local/share/claude/versions/2.1.281; strings -n 6 "$B" | … | cut -c1-500; echo ===; strings -n 6 "$B" > …`
  → `✗ Exit code 1 (eval):1: == not found`：分隔线没打出来，后面的 `strings` 落盘也没执行。
- 去掉裸 `=` 词、重排命令后，同一批工作继续推进（后续 tmux 捕获与 `cc.txt` 提取均成功）。

## 判据

1. 分隔行不要裸写：`echo '==='`（加引号）或直接换成 `----`。
2. 复合命令 exit 1、stderr 只有一行 `…: == not found` 时，先找命令文本里裸 `=` 开头的词，
   而不是怀疑 tmux / strings / 下游工具坏了。
3. 用 `;` 串多步的探针脚本，zsh 的这类展开错误会**跳过后续步骤**，排查时别只盯最后一条报错的命令。

## 边界 / 反例

- 本会话没有单独保存「给同一命令加引号后成功」的对照运行；引号修法是标准做法，但未在此切片内做 A/B。
- 报错发生在 `(eval)` 里（命令经 eval/函数体执行）；直接把命令写进交互式 zsh 时错误前缀可能不同，症状一样是 `== not found` 与非零退出。
