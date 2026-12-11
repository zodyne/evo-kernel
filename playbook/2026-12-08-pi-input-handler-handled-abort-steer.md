---
id: pi-input-handler-handled-abort-steer
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, extension, input-event, steering, abort]
triggers:
  - "想在 pi 里实现 Claude 那样不等上一轮跑完就插话"
  - "流式中的输入总被排队到本轮结束才处理（失败信号）"
  - "给 pi 扩展的 input handler 决定返回 continue 还是 handled"
  - "要做『打断当前轮并立刻送入新消息』的扩展（steer-now 类）"
  - "input handler 返回 handled 了但当前轮没停（失败信号：只接管没 abort）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2361e-02f2-71ad-b547-5d748fa2106f
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [pi-extension-jiti-inprocess-harness]
---

# 插话式输入：`input` handler 返回 `{action:"handled"}` + 主动 abort

## 主张

pi 扩展里做"打断当前轮、立刻处理新输入"，入口是 `input` 事件：对 streaming 中的输入返回 `{action:"handled"}` 接管它，并在 handler 内调用 abort 中断当前运行；idle 输入返回 `{action:"continue"}` 保持默认。实测 handler 层：idle → continue，steer → handled 且 abort 被调用 1 次，第二次 steer 仍返回 handled。本会话据此落盘了 `~/.pi/agent/extensions/steer-now/`（index.ts + README）。

## 证据（2026-12-02 会话）

1. 文档确认 input 事件能区分流式输入类型：
   `docs/extensions.md:1128: // event.streamingBehavior - "steer" | "followUp" | undefined`
2. harness 驱动 handler 的实测输出：
   `idle input -> {"action":"continue"}  steer input -> {"action":"handled"}  aborts= 1  second steer -> {"action":"handled"}`
   → 非流式走默认（continue）；流式输入被扩展接管（handled），同时 abort 计数为 1。
3. 本会话写/改文件：`~/.pi/agent/extensions/steer-now/index.ts`、`~/.pi/agent/extensions/steer-now/README.md`。

## 规则

- `continue` = 交回 pi 默认流程（流式期间就是排队等本轮结束）；想插话必须显式 `handled`，否则新输入进不去。
- 接管的同时要 abort 当前运行，handler 里两件事一起做（本会话实现：handled + abort，aborts=1）。
- 连续 steer 时每条 streaming 输入都会进 handler；重复 abort 会打断刚开始的新一轮，需自己按"当前是否已有新一轮在跑"决定是否再 abort（本条未做该对照）。

## 边界

- 只在 in-process harness 里验证到 handler 返回值和 abort 次数；**没有**在真实 TUI 里跑完整的"打断→新输入被处理"端到端。
- 没有 A/B 对照（只 handled 不 abort / 只 abort 不 handled），所以"两者缺一不可"是从实现意图推出，不是实测结论。
- abort 对当前轮已产生输出的影响未测。

## 失败信号

- handler 返回 handled 但当前轮继续输出 → abort 没调或调在了错误的对象上。
- 每次 streaming 输入都 abort，导致新回复刚开头就被下一条输入打断（连续插话时抖动）。
