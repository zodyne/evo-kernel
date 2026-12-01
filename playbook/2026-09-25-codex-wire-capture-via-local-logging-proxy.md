---
id: codex-wire-capture-via-local-logging-proxy
type: playbook
status: validated
scope: global
domain: codex-cli
tags: [codex, proxy, responses-api, wire-capture, third-party-gateway]
triggers:
  - "给 codex 接第三方网关前，想先看它实际发出什么 /responses 字段"
  - "codex 请求报字段错误，但看不到 payload（失败信号）"
  - "想留一份 codex 首个请求 JSON 作协议对账证据"
  - "base_url 已指向本地代理却收不到请求（失败信号：代理没流量）"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: []
---

# 本地日志代理抓 codex 原始请求

**主张**：想知道 codex 到底发了什么，别猜字段——把 provider 的 base_url 指向本地记录代理（本会话 `python3 proxy.py`，`PORT=8699`），首个请求会落盘成 `first_request.json`。实测首请求含 `include: ["reasoning.encrypted_content"]`、`tool_choice: "auto"`、`client_metadata.session_id`；用它对接第三方网关做协议对账，比读文档可靠。

## 证据（命令 ↔ 结果）

- `cd "$S/codex-proxy" && PORT=8699 nohup python3 proxy.py > proxy…` → `proxy up? http=501`，代理进程 26215 在跑
- codex 经代理运行 → 代理日志出现 `exec /bin/zsh -lc 'echo via-proxy' in /private/tmp/…`（模型发起的 shell 工具调用被执行）
- 解析 `first_request.json` → `include: ['reasoning.encrypted_content']`、`tool_choice: "auto"`、`client_metadata: {"session_id": "01a0ccf4-…"}`
- 用自定义 catalog 时抓到的 instructions 为 developer role、7399 字符、以 `<skills_instructions>` 开头
- `kill 26215` → `代理已停`

## 边界

- `proxy up? http=501` 是对探测端点的响应，不影响记录 codex 请求；代理只做记录，不做协议翻译。
- 本会话只抓到首个 `/responses` 请求的形态，未覆盖多轮/流式完整样本。
