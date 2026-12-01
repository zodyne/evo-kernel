---
id: claude-auto-classifier-blocks-launchd-persistence
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, auto-mode, classifier, launchd, persistence]
triggers:
  - "想让 agent 安装 launchd LaunchAgent 做持久隧道/开机自启"
  - "launchctl bootstrap 被 Claude Code auto mode classifier 拒绝，理由 [Unauthorized Persistence]"
  - "无人值守脚本需要持久后台服务，agent 想自己装 plist"
  - "被分类器拒后想原样重试或用别的工具绕过（失败信号）"
  - "在 Claude Code 里设计需要跨会话存活的本地服务"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ea6c8191-f715-42ed-a8a3-ebb8741bc181
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [claude-code-daemon-restart-classifier-block-hand-off, claude-auto-classifier-blocks-two-action-classes]
---

# Claude Code auto 模式把 `launchctl bootstrap` 装 LaunchAgent 判为 `[Unauthorized Persistence]`

**主张**：Claude Code 的 auto mode 分类器会把 `launchctl bootout` / `launchctl bootstrap`
安装 LaunchAgent（持久化后台服务）的动作判为 `[Unauthorized Persistence]` 并直接拒绝。
这不是命令语法问题，原样重试或换一种“绕过”写法都不会推进。需要跨会话存活的隧道时，
改用按需启动的 `ssh -N -R` 脚本（会话内或手动启动），或把 plist 安装交给用户执行。

**为什么**：分类器把“建立持久化”识别为一类需要人确认的动作；本次拒绝信息明确写了
`[Unauthorized Persistence]`。按需脚本已经能完成本次 GitLab 推送，不需要为了“开机自启”
去撞这条策略。

**证据（本会话命令 ↔ 结果）**
- 命令：`launchctl bootout gui/$(id -u)/com.zodyne.afm761-win-tunnel 2>/dev/null || true;
  launchctl bootstrap gui/$(id -u) /Users/zodyne/Library/LaunchAgents/com.zodyne.afm761-win-tunnel.plist`
  → `✗ Permission for this action was denied by the Claude Code auto mode classifier.
  Reason: [Unauthorized Persistence] …`
- 之后没有重试同一条命令；改为写 `tools/workflow/win-tunnel.sh`（按需隧道脚本），
  最后一条 assistant 明确「不加 launchd，改为按需运行的隧道脚本」。
- 该按需隧道随后用于 Windows 侧的 `git push` / 分支删除（见同会话的
  `To ssh://afm761-gitlab/root/afm761-dev.git  - [deleted]  debug/sync-test`）。

**边界 / 反例**
- 本条只覆盖本次观察到的 `launchctl bootstrap` / LaunchAgent 持久化；systemd user unit、
  cron、登录项等其他持久化方式没有测，不要直接外推。
- 分类器策略是版本/环境相关的；遇到不同 reason（如 `[Credential Materialization]`）
  要按那条处理，不要把所有拒绝都归到本条。
- 用户明确要求并亲手执行 plist 安装是另一条路径；agent 自己不应绕过分类器。
- 按需脚本的代价是会话/进程结束后隧道断开，下次要重新启动；这是有意的取舍。

**失败信号（未来命中即该想起本条）**
- `launchctl bootstrap` 返回 `[Unauthorized Persistence]`，而命令本身在交互终端能跑。
- 被拒后开始想“换个 launchctl 参数”“直接写 plist 再 bootstrap”或“用 nohup 起一个常驻”。
- 任务只需要本次会话内的隧道，却先去做开机自启。
