---
title: Claude Code ↔ evo-kernel 接入（2026-11-13 退役存档）
date: 2026-11-13
status: archived
---

# Claude Code ↔ evo-kernel 接入 · 退役存档

**2026-11-13 退役**，用户口径：「移除 evo-kernel 接入 claude」。此前状态见
`primer.md` 的沿革段（2026-08-12 pi 退役 → 2026-09-22 Claude 接入 → 2026-11-13 再退役）。
Claude Code 本身仍在用，只是不再与 evo 有任何自动通道。

## 退役掉的是四条通道（不是三条）

| # | 位置 | 作用 | 摘除方式 |
|---|---|---|---|
| 1 | `~/.claude/settings.json` 的 `hooks` 段 | `UserPromptSubmit`→`hook-recall`（注入）、`SessionEnd`→`hook-session-end`（登记）、`PreToolUse`(Bash\|Write\|Edit)→`hook-guard` | 整段删除，见 `settings-hooks.snippet.json` |
| 2 | `~/.claude.json` → `projects["/Users/zodyne"].mcpServers["evo-kernel"]` | `brain/evo-mcp.py` 的 MCP 版 recall（**最容易被漏掉的一条**：它不在 settings.json 里，2026-09 的第一次评估就只盘过 hook） | 删该键，`searxng` 保留 |
| 3 | `~/.claude/CLAUDE.md` 的 `## Evo-Kernel` 段 | 每个 Claude 会话都读的「用 evo 注入的经验 / 收工走蒸馏」指令（hooks 没了它就是假指令） | 见 `claude-md-evo-section.md` |
| 4 | `~/.claude/CLAUDE.md` 的 `PRIMER:BEGIN..END` 块 | 用户画像 primer，同样是每会话注入 | 删除块；`bin/evo` 的 `PRIMER_TARGETS` 同步收敛到只剩 `~/AGENTS.md` |

## 为什么第 3、4 条必须一起摘

摘掉 hook 只停了「自动注入」，CLAUDE.md 里的指令还在 —— Claude 会持续被告知
「相关经验由 hook 自动注入」，而实际什么都没注入；primer 还会把「pi + Claude 两个 harness
接入 evo」这个已失效的前提当背景读进去。这正是 doctor 第 17 项防的那类失败：
**常驻上下文里的陈旧前提比缺失更有害**。

## 恢复步骤

```bash
# 一键（会先备份 settings.json / .claude.json / CLAUDE.md）
~/Dev/evo-kernel/ops/integrations/claude-evo-hooks/restore.sh --dry-run   # 先看
~/Dev/evo-kernel/ops/integrations/claude-evo-hooks/restore.sh             # 再执行
```

脚本覆盖通道 1–3；通道 4（primer）还要两步手工：
1. 把 `~/.claude/CLAUDE.md` 加回 `bin/evo` 的 `PRIMER_TARGETS`
2. `evo primer --install`

**恢复后判据要一起翻**：doctor 第 6 项 2026-11-13 已改判为「退役确认」
（无挂载 PASS / 残留挂载 WARN），重新接入后须改回「挂载确认」，`test/smoke.sh` 组 K
的 K5/K6/K6b/K6c 四条断言同步翻转 —— 判据不跟着设计走，仪表就会全程报反
（见 `playbook/2026-09-22-check-expected-state-must-flip-with-design-decision.md`）。

## 已知代价

退役前 `inbox/session-refs.jsonl` 里 claude 侧 490 条登记、存活 94 条、未蒸馏 13 条。
2026-11-13 同一次清理里按用户决定「直接删，这 13 条放弃」，随 `~/.claude/projects/`
一起删除 → 490 条全部失效，`evo doctor` 第 15 项近 30 天窗口 100% 失效属预期账面。
