---
id: avante-acp-claude-code-buffer-output
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [avante, ACP, claude-code, buffer, nvim]
triggers:
  - "nvim 里要 claude 输出落非终端 buffer，希望输入框/滚动不受全屏 TUI 影响"
  - "评估 nvim 里接 Claude Code 的方案：终端模拟（sidekick）vs avante ACP"
  - "avante.nvim 的 provider 该配 claude-code（ACP）还是直连 API"
  - "想 headless 驱动 avante 的 ACP 会话做冒烟测试"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [avante-acp-claude-agent-bridge-package, nvim-main-screen-cli-input-box-anchor-bottom, nvim-terminal-alt-screen-kills-scrollback]
---

# nvim 里要 buffer 形态的 Claude 交互：avante.nvim 走 claude-code ACP provider

## 主张

本次最终落地的方案是新增 `config/nvim/lua/plugins/avante.lua`，`provider = "claude-code"`（ACP，非直连 API），依据是「输出落普通 buffer」（指非终端 buffer：实测 `ft=Avante`、`buftype=nofile`，不经过终端 TUI 的全屏渲染）。headless 实测一次 ACP 提交在 20s 内收到回复（`Say exactly: HELLO-AUTO` → `SUBMITTED`、`结束 t=20s`），会话头部记录 `ACP: claude-code`。

## 为什么

终端方案（sidekick 里跑 claude）受 CLI 全屏 TUI/备用屏行为影响，输入框位置与 scrollback 都难稳定；ACP provider 把对话放进 nvim 自己管理的 buffer 后，滚动与布局不再由 CLI 的全屏渲染决定。

## 证据（切片命令 ↔ 结果）

- 末条 assistant 落地表：`provider = claude-code（ACP，非直连 API）`，依据 `输出落普通 buffer`；新增 `config/nvim/lua/plugins/avante.lua`。
- headless 驱动：`av_run5.sh` → 初始 `ft=Avante bt=nofile lines=3 || ft=AvanteInput bt=nofile lines=1`；`提交: Say exactly: HELLO-AUTO SUBMITTED  结束 t=20s`。
- 会话导出头部：`- Datetime: 2026-09-22 10:15:14 / - ACP: claude-code / - Model: deepseek-v4-flash`。
- 驱动过程中按 `filetype=Avante` buffer 行数跟踪回复（`total_lines=567`），确认内容确实落在 buffer 而不是终端屏上。

## 边界

- 只验证了一次短问答往返；工具调用、权限确认流程、长时间稳定性未在本条覆盖。
- 这是「让 claude 输出进 buffer」的集成选择，不代表终端方案的输入框问题已被解决（见 related 的两条 terminal 条目）。
