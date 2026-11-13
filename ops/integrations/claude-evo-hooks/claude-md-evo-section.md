<!-- 2026-11-13 从 ~/.claude/CLAUDE.md 摘除的 evo 使用段（原文留档，供恢复时回填） -->

## Evo-Kernel（经验系统 · fail-open · 内核 ~/Dev/evo-kernel）

- 开工：相关经验由 hook 自动注入（首条 prompt 触发，同 session 去重）；需补充时 `evo recall --task "<任务描述>"`。
- 干活中发现坑/技巧：`evo capture "..."`（捕获与整理解耦，不打断心流）。
- 收工：有价值时走蒸馏（/skill:evo-learn）：`evo slice` 抽硬证据 → 对账注入清单 → 写提案 → 人审 → `evo curate` 入库。
- 引用注入条目用其 id；若注入经验实际帮到/误导了你，告知用户（或 `evo adopt/reject --ids <id>`）。
- 规范：~/Dev/evo-kernel/SCHEMA.md；技能：/skill:evo-recall · evo-capture · evo-learn · evo-reflect。

---
