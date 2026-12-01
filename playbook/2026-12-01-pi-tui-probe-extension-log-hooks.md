---
id: pi-tui-probe-extension-log-hooks
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, tui, extension, debugging, instrumentation, probe, session-start, factory]
triggers:
  - "pi 扩展的 TUI hook（session_start / getEditorComponent / setFooter）看起来没被调用"
  - "自绘 UI 不生效，但不知道是扩展没加载、hook 没触发、还是被别的扩展覆盖"
  - "要确认 setEditorComponent 的 factory 在 session_start 时刻是不是 undefined"
  - "想拿到 pi 启动期 UI hook 的调用顺序与时间线"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23090-921a-766c-8291-49070f034fdc
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [pi-status-area-widget-multi-source-attribution, pi-tui-editor-footer-slot-conflict]
---

# TUI hook 不生效时先上探针扩展：把调用时间线写到 /tmp 日志，再判是没触发还是被顶掉

## 主张

当自绘 UI（编辑器 / footer / working 行）在界面上不出现时，不要靠反复改渲染代码和肉眼猜；写一个只做日志的探针扩展（本会话是 `/tmp/claude-ui-probe.ts`、`/tmp/token-probe.ts`），在 `session_start`、`getEditorComponent` 以及 `message_start` / `message_end` 等 hook 里向 `/tmp/<name>.log` 追加“ISO 时间戳 + 事件名 + 关键字段”，在 tmux 里起一次 pi 后读日志。这样可以把“扩展没加载 / hook 没触发 / factory 为空 / 被别的扩展覆盖”拆成可证伪的几格。

## 证据（本会话切片，命令 ↔ 结果）

- 探针文件确实落盘：切片“写/改文件”列出 `/tmp/claude-ui-probe.ts` 与 `/tmp/token-probe.ts`。
- 运行：`rm -f /tmp/claude-ui-probe.log; cd … && tmux new-session -d -s tui-p -x 120 -y 40 "env -u PI_SESSION_FILE …"` → 日志头部：
  `=== log === 2026-12-01T08:14:36.159Z session_start reason=startup mode=tui 2026-12-01T08:14:36.159Z getEditorComponent p…`
  说明 hook 被触发、且能拿到 mode/reason 这类上下文。
- 第二次探针改在 `session_start` 里直接打 factory：`2026-12-01T08:18:28.691Z probe session_start reason=startup mode=tui editorFactory=undefined` —— 启动瞬间编辑器工厂**尚未设置**，这解释了为什么在 `session_start` 里做“是否已有编辑器”的判断会误判。
- 同一手法用于消息事件：token 探针日志 `2026-12-01T09:05:44.353Z start role=system usage=undefined` / 同刻 `end role=system usage=undefined` —— 直接看到 `usage` 字段可以是 undefined，而不是凭界面猜。
- 有了时间线后才定位到竞争方：README 结论“扩展本身正常加载… **根因**：`pi-cc-extensions` 1.0.24 新增了 `feature/shell/prompt-…`”。

## 边界 / 反例

- 探针只能证明“hook 被调用 / 字段值是什么”，不能证明“屏幕上渲染成什么样”；视觉结论仍要 `tmux capture-pane`（见 `pi-tui-ab-verify-nested-pi-in-tmux`）。
- `editorFactory=undefined` 是**时刻性**事实：它只说明 session_start 那一刻没有 factory，不能推出该扩展永远不会设 editor，也不能推出扩展坏了。
- 探针要写 `/tmp`，不要写进 `~/.pi/agent/extensions/` 造成长期加载；用完删日志与探针文件（本会话末尾清理了 `/tmp/token-probe*`、`/tmp/claude-ui-probe*`）。
- 切片里日志路径与部分事件名被截断（`getEditorComponent p…`），复用前按当前 pi 版本的 `ExtensionAPI` 类型对齐 hook 名与参数，别照抄截断字符串。
