---
id: pi-working-line-token-count-not-live-signal
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, tui, working-line, token-count, usage, streaming, false-signal]
triggers:
  - "pi working 行一直显示 `0 tokens`，怀疑模型卡住 / 没有输出（失败信号）"
  - "自绘 spinner 想按『等首 token / 正在出字』切换箭头或文案"
  - "想用 token 计数判断流式是否开始、是否在推进"
  - "working 行的 token 数在整段输出期间一动不动"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23090-921a-766c-8291-49070f034fdc
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [pi-status-area-widget-multi-source-attribution]
---

# working 行的 token 计数不能当活性信号：流式期间可以一直是 0

## 主张

pi 自绘 working 行里的 token 计数不是逐 delta 累计的实时量，而是取自 `usage.output`；实测在一个正在产出文本的回合里，计数可以长时间停在 `0 tokens`。因此 `0 tokens` 不能推出“模型卡住 / 没有输出 / 扩展没收到事件”。要判阶段，应绑定事件：`agent_start` 与 `thinking_delta` 表示等待/思考，首个 `text_delta` 或 `toolcall_delta` 表示正文/工具参数开始流出。

## 证据（本会话切片，命令 ↔ 结果）

- claude-ui 的 working 行（`↑` 风格）在整段观察窗内全是 0：tmux 抓屏 `t= 1s  ↑ 0 tokens` … `t= 7s  ↑ 0 tokens`。
- ccstyle 的 working 行（`↓` 风格）同样：`t= 3s  ✻ Noodling… (3s · ↓ 0 tokens · esc to interrupt)`、`t= 6s  ✢ Noodling… (6s · ↓ 0 tokens …)`；到 `t=21s` 时抓屏里已经出现成段正文（“30 行，每行一句…”），说明该回合确实在产出。
- 一个只需回 “ok” 的短回合，4 秒时仍是 `✢ Conjuring… (4s · ↑ 0 tokens · esc to interrupt)`。
- 计数来源写在当日的 README 修正记录里：`sed -n '66,72p;82,88p' ~/.pi/agent/extensions/claude-ui/README.md` → “**箭头与计数修正**（同日）： 1. 箭头：计数是 `usage.output`（模型…”（截断）。
- 事件名有实际类型可依：`rg -n 'type: "thinking_delta"|type: "text_delta"|type: "toolcall_delta"'` → pi-ai 的 `dist/types.d.ts` 同时定义了这三种 delta。
- 末条 assistant 给出的修法即按阶段切箭头：`agent_start` / 等首 token（`thinking_delta`）→ `↑`；首个 `text_delta` / `toolcall_delta` → `↓`；下一条 assistant 消息开始 → 回到 `↑`。

## 边界 / 反例

- 计数为 0 **不**证明输出 token 为 0：可能只是 `usage` 尚未回填。别把它写进“本次消耗”的统计。
- 反向也不成立：计数非 0 只说明 usage 有了值，不说明当前仍在流式输出（工具等待期间同样可能非 0）。
- 箭头方向是产品语义选择（`↑` 等待 / `↓` 出字），不能从计数大小推导；切片里两个扩展分别用 `↑`、`↓` 展示同一个 0。
- 切片只留下 `role=system` 的 `usage=undefined` 两行探针日志，未覆盖 assistant 消息的 usage 时序，所以本条不断言“usage 何时必定可用”，只断言“不能拿 0 当活性判据”。
