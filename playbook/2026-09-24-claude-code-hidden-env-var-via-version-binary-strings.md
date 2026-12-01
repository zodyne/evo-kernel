---
id: claude-code-hidden-env-var-via-version-binary-strings
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-code, env-var, binary-strings, tmux, truecolor, version-pin]
triggers:
  - "Claude Code 在 tmux 里真彩色/透明表现不对，文档和 --help 里找不到对应开关"
  - "要给 Claude Code 找未文档化环境变量（失败信号：官方文档翻不到）"
  - "Claude Code 升级后，想复查之前依赖的隐藏开关是否还在"
  - "想确认某段 TUI 文案/按键提示出自哪个版本的内置字符串"
created: 2026-09-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:62610bf5-8c58-4780-bd2a-576e9e1f5360
last_verified: 2026-09-24
superseded_by: null
schema_version: 1
related: [claude-code-workflow-subagent-internals, packed-js-binary-forensics-use-rg-a]
---

# Claude Code 的隐藏开关去版本二进制里挖：`strings` 挖到 `CLAUDE_CODE_TMUX_TRUECOLOR`

**主张**：Claude Code 的行为开关不止文档里那些。当前版本的二进制在
`~/.local/share/claude/versions/<version>`，可以直接 `strings -n 6 | rg` 挖内置字符串——
本会话在 2.1.281 里挖到未文档化环境变量 `CLAUDE_CODE_TMUX_TRUECOLOR`，并写进 `~/.claude/settings.json` 的 `.env`（写前先做备份）。

## 证据（2026-09-24 本会话，命令 ↔ 结果）

- `B=~/.local/share/claude/versions/2.1.281; strings -n 6 "$B" | rg -o '.{0,160}TMUX.{0,160}' | rg -i 'color|truecolor|256|level' | head -8`
  → `CLAUDE_CODE_TMUX_TRUECOLOR XTURES_ROOT:()=>rL,CLAUDE_CODE_TEST_FORCE_DENY:()=>$p,CLAUDE_CODE_TEST_NO_GIT_BASH:()=>qp,CLA…`
- `cd ~/.claude && cp settings.json settings.json.bak-20260924-pretmuxtruecolor && jq '.env.CLAUDE_CODE_TMUX_TRUECOLOR="1"' settings.json > settings.json…`
  → 写入成功（输出 `"1"`）。
- 同一二进制先落盘再挖 UI 文案也成立：`strings -n 6 "$B" > …/scratchpad/cc.txt` 后
  `rg -o '.{0,150}to cycle.{0,150}' cc.txt` → `to cycle between manual mode, auto-accept edit mode, and plan mode` / `to cycle permission modes`。
- 旁证（非严格 A/B）：在 tmux 会话里用 `env -u TMUX -u TMUX_PANE` 跑 claude，捕获输出里出现 24-bit 前景色序列 `^[[38;2;26;27;38m`。

## 判据

1. 先定位**当前运行版本**的目录 `~/.local/share/claude/versions/<version>`（版本号随升级变，只对当前版本取证）。
2. 挖环境变量：按关键词（`TMUX` / `COLOR` / `LEVEL`…）过滤 `strings` 输出并用 `rg -o` 带上下文截取；
   挖 UI 文案就换宽一点的上下文宽度，例如 `.{0,150}<关键词>.{0,150}`。
3. 命中后小步应用：写 `settings.json` 前做 `.bak-<日期>-<语义名>` 备份（本会话做法），便于对照与回滚。

## 边界 / 反例

- `strings` 只能证明「二进制里有这个字符串」，**不证明开关真的改变行为**。本会话只验证到：字符串存在 + 设置写入成功 +
  一次 TMUX 被 unset 时输出了 truecolor 序列；**没有**做「开/关 `CLAUDE_CODE_TMUX_TRUECOLOR`」的 A/B 对照。
- 升级 Claude Code 后路径里的版本号会变，旧版本的取证不自动延续，需要重新挖。
- 落盘后的文本也可能夹大量二进制碎片，别在原始 `strings` 流上一路叠 `cut` —— macOS 的 `cut -c` 会踩非法字节序列而 exit 1。
- 同一二进制的检索手法另有当天一条提案 `packed-js-binary-forensics-use-rg-a`：它主张直接 `rg -a -o` 扫二进制，并实测 `strings | grep` 命中的是拼接字符串池、噪声大。本会话的 `strings -n 6 | rg -o` 确实命中了目标串；若 `strings` 输出呈现「无空格长单词池」，按那条切到 `rg -a -o`。
