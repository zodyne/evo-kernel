---
id: gateway-403-precharge-quota-not-context-limit
type: lesson
status: candidate
scope: global
domain: gateway
tags: [nanoradar, gateway, quota, 403, context-window, probe]
triggers:
  - "网关探针加大 prompt 后收 HTTP 403，想判是上下文超限还是余额不足"
  - "报错含 预扣费额度失败 / 用户剩余额度（失败信号：误当成 context window 上限）"
  - "想探 deepseek 在 nanoradar 网关上的真实上下文窗口"
  - "余额见底时继续跑大 prompt 探针，结论不可用"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: [pi-contextwindow-960k-gateway-probe, novasky-deepseek-max-tokens-param-ceiling]
---

# 网关 403 带预扣费文案 = 余额/配额拒绝，不是上下文超限

**主张**：nanoradar 网关在预扣费失败时返回 HTTP 403，body 为 `预扣费额度失败, 用户剩余额度: ¥…`。这是余额/配额拒绝，不是上下文超限——不能拿它当 context window 上限的证据。本会话逐级塞大输入的探针里，`~119,999 token（0.48MB）` 这一档就是这样被拒的。

## 证据（命令 ↔ 结果）

- `python3 probe_limits.py`（逐级塞大输入）→
  `=== L) 真实上下文窗口：逐级塞大输入，看在哪一档被拒 ===`、
  `~119,999 token（0.48MB）: ✗ HTTP 403: {"error":{"message":"预扣费额度失败, 用户剩余额度: ¥1.061391,…`（切片在余额数字处截断）

## 边界

- 没有证据说明 119,999 token 是否超过真实窗口；本条只声明 403 文案的归因，别反推窗口上限。
- 要探真实窗口：先保证余额充足再重跑探针，并对照网关模型清单里的窗口元数据。
