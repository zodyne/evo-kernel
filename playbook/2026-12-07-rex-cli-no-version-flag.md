---
id: rex-cli-no-version-flag
type: lesson
status: validated
scope: global
domain: cli-tooling
tags: [rex, cli, version-probe, toolchain-detection]
triggers:
  - "用 for 循环批量跑 `<tool> --version` 探测本机工具链"
  - "rex --version 报 Error: unknown flag: --version（失败信号）"
  - "想确认本机装没装 rex、或想拿 rex 的版本号"
  - "批量探测里某个工具打出 usage 而不是版本号，准备记成『工具没装 / 坏了』"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f0d-8a21-70a6-8dc1-78e111022374
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [write-cli-must-not-probe-with-help-flag, rex-init-lua-override-preflight]
---

# rex 没有 `--version`：探测它用 `--help` / `whoami --json`，别把 unknown flag 当成「没装」

## 主张

`rex` 不接受 `--version`。用统一的 `for tool in ...; do "$tool" --version; done` 批量探测会在这里拿到 `Error: unknown flag: --version` 而不是版本号——必须把它读成「这个 flag 不支持」，不能读成「rex 不可用」。可用的探测面是 `rex --help`、`rex whoami --json`、`rex __internal skill`。

## 证据（2026-12-07 会话）

1. 批量探测：`for tool in rex pi claude node npm git brew lazygit jq uv bun python3; do printf '\n> %s --version\n' "$tool"; "$tool" --version | head -n 2; done`
   → 在 `> rex --version` 处输出：

   ```
   Error: unknown flag: --version
   Usage:
     rex [command] [flags]
   Run "rex --help" for more information
   ```

2. 同会话里 rex 的真实探测手段可用：
   - `rex __internal skill` → 打印内置使用说明（`# Rex  Manage sessions, arrange panes, and run commands...`）；
   - `rex whoami --json` → 返回 JSON（`hasSession/hasWindow/hasBlock` 均为 true）。

## 规则 / 边界

1. 工具链批量探测循环里，rex 这类「子命令式 CLI」要单独给探测参数（`--help`），不要和 `--version` 一族混在一个模板里。
2. 看到 `Error: unknown flag: <flag>` + `Usage:` 就判定「不支持该 flag」，继续往下走；不要据此下「没装」或「已损坏」的结论。
3. 边界：本会话**没有**拿到 rex 的版本号，切片里也没有任何 rex 版本输出——不要臆造 `rex version` 之类的命令。
