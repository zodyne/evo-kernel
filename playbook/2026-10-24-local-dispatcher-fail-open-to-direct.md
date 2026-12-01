---
id: local-dispatcher-fail-open-to-direct
type: playbook
status: validated
scope: global
domain: claude-code
tags: [claude-code, dispatcher, fail-open, fallback, launcher]
triggers:
  - "给 Claude Code / CLI 加本地 dispatcher 时，dispatcher 起不来会不会拖垮整个入口"
  - "启动器报 '分流器没起来，降级为直连'"
  - "多后端启动器要做故障降级，避免本地端口单点"
  - "dispatcher 端口被占/脚本缺失时，CLI 还能不能继续用（失败信号：直接退出）"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f97d1200-9c8a-416a-9900-a64aa7612d93
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [claude-router-502-synthesized-vs-upstream]
---

# 本地 dispatcher 起不来时，启动器应降级直连并明确告知

**主张**：把本地 dispatcher 作为 claude 启动器的一个可选层，而不是硬依赖：dispatcher 起不来时，启动器应回退到直连后端，并明确打印「分流器没起来，降级为直连（只能重启切换后端）」。实测把 `claude-ds` 里的 dispatch 路径改成不存在的 `dispatch-nope.mjs` 后，仍返回 `pong`，说明 CLI 没有被本地端口故障拖死；代价是会话内热切换不可用，必须重启才能恢复。

**为什么**：dispatcher 只是「按 model 名选上游」的增强层；它的启动失败（脚本缺失、端口占用、依赖缺失）不应让整个 CLI 不可用。显式 warning 让用户知道当前处于降级态，避免误以为还能 `/model` 热切换。

**证据（切片命令 ↔ 结果）**：
- `SP=...; sed 's#/dispatch.mjs#/dispatch-nope.mjs#' ~/bin/claude-ds > $SP/claude-ds-broken; ...` → `== fallback (dispatcher cannot start) == claude-ds: 分流器没起来，降级为直连（只能重启切换后端） pong ...`。
- 同一行结果里的 `pong` 是 `-p "reply with exactly: pong"` 的答案，证明降级后请求仍能到达后端。

**边界 / 反例**：
- 只测了「dispatch 脚本路径不存在」这一种启动失败；端口被占、dispatcher 启动后崩溃、上游不可达等情形未验证。
- 降级后只能直连一个默认后端，切换能力丢失；这不是「dispatcher 故障对用户无影响」，而是「至少 CLI 还能用」。
- 若启动器把 dispatcher 的端口写死并让 Claude Code 指向它，降级时必须同时改回直连的 base URL，否则仍会打空端口；本条的 `pong` 证明该启动器做到了这一点。
