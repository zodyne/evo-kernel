---
id: claude-code-bash-timeout-background-task-output-path
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, bash-tool, background-task, output-file, forensics, macos]
triggers:
  - "Claude Code Bash 工具返回 Command did not complete within its <N>s timeout and was moved to the background (ID: …)"
  - "命令被转后台后要看它的输出，却只有主会话里那条提示（失败信号：不知道文件在哪）"
  - "在 macOS 上找 /private/tmp/claude-501/.../tasks/<id>.output 的归属"
  - "打算重跑那条超时命令来拿它之前的输出"
  - "排查 claude-501 临时目录下 tasks/*.output 是什么、能不能当证据"
created: 2026-09-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9f519245-57c3-44e4-83d6-692a29e61e62
last_verified: 2026-09-26
superseded_by: null
schema_version: 1
related: [pi-bash-truncated-output-full-output-path]
---

# Claude Code 命令超时转后台后，输出落在 /private/tmp/claude-501/<项目>/<会话>/tasks/<id>.output

**主张**：Claude Code 的 Bash 工具在命令超过工具超时后，会把它转入后台并提示 `Output is being written to …`；本机实测该输出路径为 `/private/tmp/claude-501/<cwd-slug>/<session-id>/tasks/<task-id>.output`（`claude-501` 对应当前 uid）。要看这条命令已产出的输出，直接 `cat`/`tail`/`grep` 这个文件即可，不要为拿输出重跑同一条命令。

**证据（切片命令 ↔ 结果）**：
- `…/matlab -batch "disp(version); disp(license('test','Signal_Toolbox'))"` → `Command did not complete within its 240s timeout and was moved to the background (ID: biy1yhh4x). Output is being written to …`（切片把路径截断）。
- 随后的命令直接读该文件：`cat /private/tmp/claude-501/-Users-zodyne-Dev-ccm-sim/9f519245-57c3-44e4-83d6-692a29e61e62/tasks/biy1yhh4x.output | tail -3`（路径结构与上一条提示逐段吻合：`claude-501` → 项目 slug `-Users-zodyne-Dev-ccm-sim` → 会话 id → `tasks/biy1yhh4x.output`；任务 ID 与转后台提示里的 ID 相同）。

**边界**：
- 本会话只对 1 个后台任务做了读取；该次 `cat` 的输出与同一命令链里另一条 python 命令的输出混在一起，未单独确认 MATLAB 文件的完整内容——「路径存在且可读」是确定的，「内容完整」未验证。
- 路径前缀 `claude-501` 是 uid（本机 501）；换用户/机器要按实际 uid 与系统 tmp 目录前缀调整。
- 这是 Claude Code 的行为；pi 把被截断的输出落盘到别的路径（见 related）。
