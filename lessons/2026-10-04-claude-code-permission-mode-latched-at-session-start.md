---
id: claude-code-permission-mode-latched-at-session-start
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, permissions, settings, session, auto-mode, verification]
triggers:
  - "改完 ~/.claude/settings.json 的 permissions，当前会话行为没变，怀疑配置没生效（失败信号）"
  - "要验证 Claude Code 权限配置改动是否真的生效，拿旧会话跑对照"
  - "运行中的会话持续被 auto 分类器拦截，而 settings 已写 defaultMode:default / disableAutoMode:disable"
  - "同一台机器上新旧会话的 permission mode 不一致，想判断以谁为准"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:18e3ee13-8603-474b-b7ce-4d9b3f891bd0
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [claude-model-slash-command-global-default, claude-live-session-detection, claude-settings-json-bak-forensics, auto-approval-classifier-outage-blocks-bash]
---

# Claude Code 的 permission mode 在会话启动时定下：改完 settings 必须开新会话验证

**主张**：运行中的 Claude Code 会话**不会**拾取 `~/.claude/settings.json` 里 `permissions` 的后续改动——
本会话把 `defaultMode` 改成 `default`（并加 `"disableAutoMode": "disable"`）后，正在跑的会话 transcript 里
42 条 `type: permission-mode` 记录仍全是 `"auto"`，并继续被 auto 分类器拦截；同一时刻新建的会话才记为
`"default"`，且实测 opaque 命令正常执行、`sonnet→anthropic` 增量为 0。**验证这类配置改动必须开新会话**，
不能拿旧会话「行为没变」当作「配置没生效」的证据。

**为什么**：改完 settings 后旧会话继续按启动时的权限模式（auto）跑，会持续产生分类器调用并被拦，
外观和「配置写错/没生效」一模一样；实际这是会话级快照，不是文件级失效。混同两者会把排查导向错误方向
（反复改文件、怀疑 settings 优先级链、找「谁把 defaultMode 设回 auto」）。

**证据（本会话命令 ↔ 结果）**：

- 旧会话（18e3ee13）transcript：`grep -o '"type":"permission-mode","permissionMode":"[a-z]*"'` 按出现顺序
  输出全为 `auto`（`=== 真正的 permission-mode 记录 === 42  42 "type":"permission-mode","permissionMode":"auto"`）；
  同期 `sed -n '21,23p' ~/.claude/settings.json` → `"permissions": { "defaultMode": "default" }`
  （后一版为 `"defaultMode": "default", "disableAutoMode": "disable"`）。
- 新会话（567c3037，17:00 新建、949 B）：`=== 本会话(567c3037) 的模式时间线 === 1 "type":"permission-mode","permissionMode":"default"`。
- 新会话实测（fresh-session-verify.sh）：`① 工具是否执行（opaque 命令需要分类器判定）=== 执行了: hello`；
  `② 主 router 计数增量 === sonnet→anthropic 增量 = 0  gateway 增量 …`。
- 旧会话在同一时间窗仍报 `Permission for this action was denied by the Claude Code auto mode classifier`。

**边界 / 反例**：

- 锚定 CLI 2.1.277 本机观测；只验证了 `permissions` 这一类键，不主张所有 settings 字段都必须新会话才生效。
- 本会话期间 settings.json 被多次来回改（`auto` ↔ `default` 切换），本条只以「settings 为 default/disable
  而旧会话仍 auto」的时间窗为证据；做这类对照时要记下当时的文件内容与 mtime。
- transcript 的 `permission-mode` 记录是观测窗口，不等于 CLI 内部全部状态；其它设置（如 model/env）的生效时机未验证。
