---
id: avante-acp-claude-agent-bridge-package
type: lesson
status: candidate
scope: global
domain: nvim-tooling
tags: [avante, ACP, claude-code, npm, claude-agent-acp]
triggers:
  - "给 avante.nvim 配 claude-code ACP provider，不确定要装哪个 npm 桥接包"
  - "看到 avante 文档同时点名 acp-claude-code 与 @agentclientprotocol/claude-agent-acp，不知道选哪个"
  - "装了 ACP 桥但 avante 会话起不来（失败信号：claude-agent-acp 不在 PATH / 版本很旧）"
  - "要核对本机 claude ACP 桥的版本与维护状态"
created: 2026-09-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:89d2a84a-0564-4dd9-af2a-c7f7bd71a301
last_verified: 2026-09-30
superseded_by: null
schema_version: 1
related: [avante-acp-claude-code-buffer-output]
---

# avante 的 claude-code ACP 桥用 @agentclientprotocol/claude-agent-acp，别装旧的 acp-claude-code

## 主张

本次接通 avante.nvim 的 claude-code ACP 用的是 npm 包 `@agentclientprotocol/claude-agent-acp`：全局 `npm i -g` 后落在 `/opt/homebrew/bin/claude-agent-acp`；实测版本 0.79.0，且上游仍在发版（`npm view` 显示 0.78.0 发布于 2026-09-15）。另一个被 avante 文档点名的 `acp-claude-code` 停在 0.8.0。选包时先核版本与发版时间，别装到旧包上。

## 为什么

两个包名字相近、avante 文档都提到；版本号相差一个数量级且发布时间不同，说明维护状态不同。装错包会得到一个长期不更新的桥。

## 证据（切片命令 ↔ 结果）

- `npm view @agentclientprotocol/claude-agent-acp version dist-tags.latest` → `version = '0.79.0'`、`latest = '0.79.0'`；同命令查发布时间可见 `0.78.0 2026-09-15`。
- 两个包对照（avante 文档点名的 Claude 包）：`acp-claude-code version=0.8.0 latest=0.8.0`；`@agentclientprotocol/claude-agent-acp` 为上述 0.79.0。
- `npm i -g @agentclientprotocol/claude-agent-acp` → `added 105 packages in 8s`；`which claude-agent-acp` → `/opt/homebrew/bin/...`。
- 隔离实例加载 avante：`avante loaded: true`，`acp providers: gemini-cli, codex, goose, claude-code, kimi-cli, opencode`。

## 边界

- 本条记录的是「实际接通所用的包/版本/落点」；avante 源码里 provider 的 command 字段到该二进制的绑定关系，本切片未完整落盘（`acp_client.lua` 全文被截断）。
- 版本号会继续变，选包前重新 `npm view` 核对，不要照抄 0.79.0。
