---
id: claude-code-model-picker-min-version-gate
type: playbook
status: validated
scope: global
domain: claude-code
tags: [model-catalog, min-version, model-picker, claude-code-update]
triggers:
  - "Claude Code /model 选择器里没有刚发布的新模型，而远程 catalog 已列出（失败信号）"
  - "排查某模型（如 claude-opus-5-5）为什么在本机 Claude Code 里选不到"
  - "看到模型条目的 min_claude_code_version 高于本机 claude --version（失败信号：版本门槛未达）"
  - "想核对 Claude Code 的模型清单来源，不确定是不是本地硬编码"
  - "要拉 downloads.claude.ai/model-catalog/v1/catalog.json 或查 ~/.claude/cache/model-catalog 缓存"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:d0523383-1e37-423d-b19c-091e8d577b59
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: []
---

# 新模型在 Claude Code 选择器里不显示：先查 min_claude_code_version 门槛

## 主张

Claude Code 的模型清单不是本地硬编码，而是来自远程 model catalog（`https://downloads.claude.ai/model-catalog/v1/catalog.json`），本机缓存在 `~/.claude/cache/model-catalog/`。catalog 里的模型条目带 `min_claude_code_version` 字段，客户端二进制实现了该过滤：本机 CLI 版本低于门槛时，即使 catalog 已收录该模型，`/model` 选择器也不会显示（本例 `claude-opus-5-5`，门槛 2.1.280，本机 2.1.273）。所以排查「新模型选不到」时，先比对 `claude --version` 与 catalog 条目里的 min_claude_code_version，而不是翻 settings.json / 账号配置。

## 证据（命令 ↔ 结果）

- `curl -s -m 20 --proxy http://localhost:1080 https://downloads.claude.ai/model-catalog/v1/catalog.json ...` → `http=200 size=134837`
- python 解析该 catalog → `catalog version: 1050 issued: 2026-09-23T22:04:26Z expires: 2026-09-30T22:04:26Z`，顶层含 `surfaces.cc`（键：`model_selector_state` / `model_selector_config`）
- `claude-opus-5-5` 出现在 catalog 的 `cc.model_selector_state[0].thinking_by_model[1].id` 等位置
- 模型表含 `min_claude_code_version` 列；`~/.local/share/claude/versions/2.1.273` 二进制 `strings -a | grep min_claude_code_version` 命中该字段名（过滤在客户端实现）
- 版本比对：`=== 当前版本 2.1.273 vs 门槛 2.1.280 === 2.1.273 < 2.1.280`
- 本地缓存路径：`~/.claude/cache/model-catalog/`，其中 `*-cc.json` 的 `fetchedAt: 2026-09-21 09:46:00`、`staleAt: 2026-09-21 10:49:47`（缓存已过期）
- 升级后：`claude --version` → `2.1.281 (Claude Code)`，`~/.local/share/claude/versions/2.1.281` 二进制出现

## 边界

- 观测于 2026-09-24，CLI 2.1.273 / 2.1.281，catalog version 1050；catalog schema 与模型表随服务端更新变化，复现时重新拉取。
- 切片里只确认版本升到了 2.1.281（≥ 门槛），未包含升级后 picker 实际显示 `claude-opus-5-5` 的输出；「升到门槛以上就一定会出现」尚未被本次证据直接验证。
- 拉远程 catalog 用了本机代理 `--proxy http://localhost:1080`；其他环境的直连/代理条件未验证。
- 本地缓存过期（staleAt 已过）时选择器是否强制刷新、缓存与远程谁优先，本次未测。
