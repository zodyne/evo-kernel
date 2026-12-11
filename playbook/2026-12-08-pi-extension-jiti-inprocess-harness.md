---
id: pi-extension-jiti-inprocess-harness
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, extension, testing, jiti, unit-test]
triggers:
  - "改完 pi 扩展的 index.ts，想先做一次不起 TUI 的冒烟"
  - "要断言 pi 扩展 handler 的返回值 / abort 调用次数，而不是看 TUI 表现"
  - "pi -p 跑扩展命令不执行，headless 验不了扩展逻辑（失败信号）"
  - "harness 报 Cannot find module 'jiti'（失败信号：没从 pi 依赖树里找）"
  - "加载扩展入口后 events 列表为空（失败信号：桩对象字段名不对）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2361e-02f2-71ad-b547-5d748fa2106f
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [pi-extension-command-print-json-mode-unavailable, pi-extension-tool-details-verify-via-mode-json, pi-extension-sync-exec-blocks-event-loop]
---

# 用 pi 自带 jiti 在 /tmp 里直接加载扩展入口做 handler 级单测

## 主张

验 pi 扩展不必起 TUI 或真实会话：用 pi 依赖树里的 jiti，在 /tmp 的 harness 里直接 `import` 扩展的 `index.ts`，传入一个只实现 `on(event, handler)` 的桩对象，就能拿到扩展注册的事件与 handler，再手动调用、断言返回值与副作用。事件注册 → handler → 返回值/abort 计数，全部变成同步可断言的函数调用。

## 证据（2026-12-02 会话，命令 ↔ 结果）

1. `cd /tmp && node --version && node --input-type=module -e "import { createJiti } from '/opt/homebrew/lib/node_modules/@earendil-works/pi-coding-agent/node_modules/jiti/...'"`
   ↳ `v26.7.0`
   ↳ `loaded: function`
   ↳ `events: [ 'agent_settled', 'input' ]`

   → 扩展默认导出是函数；桩 API 收齐了该扩展注册的两个事件，不需要启动 pi。

2. 同一 harness 再驱动 handler：
   `idle input -> {"action":"continue"}  steer input -> {"action":"handled"}  aborts= 1  second steer -> {"action":"handled"}`
   → 直接观测到 handler 返回值与 abort 调用次数（1 次），这就是"无 UI 冒烟"能拿到的东西。

## 做法

1. 在 /tmp 建 harness，`node --input-type=module` 跑（实测 node v26.7.0）。
2. `createJiti` 从 **pi 安装目录的依赖树**导入：`/opt/homebrew/lib/node_modules/@earendil-works/pi-coding-agent/node_modules/jiti/...`；不要 `import 'jiti'`（全局没有）。
3. `await jiti.import('<ext-dir>/index.ts')` 取默认导出并调用，传入桩 `{ on(ev, fn) { handlers[ev] = fn }, ... }`。
4. 直接 `await handlers.input(text, [], 'user', 'steer')`，断言返回的 `{action:...}`，并统计桩上的 abort 调用数。

## 边界

- 桩只覆盖被测 handler 实际用到的 API 字段；没桩到的调用是 undefined，不能据此推断"真实 pi 里也会这样"。
- jiti 路径绑定 pi 1.7.0 的依赖树；升级 pi 后先 `ls .../node_modules/jiti` 确认路径还在。
- 只证明 handler 级行为，不覆盖 TUI 按键路由、真实排队/中断的端到端表现。

## 失败信号

- `Cannot find module 'jiti'` → 用了裸 import，而不是 pi 依赖树里的绝对路径。
- `loaded:` 打印的不是 `function` → 入口不是默认导出，或没走 jiti 的 TS 转译。
- `events: []` → 桩的 `on` 没被调用，或字段名写错（pi 用 `on`）。
