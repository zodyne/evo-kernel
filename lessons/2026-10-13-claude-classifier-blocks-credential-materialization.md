---
id: claude-classifier-blocks-credential-materialization
type: lesson
status: candidate
scope: global
domain: claude-code
tags: [claude-code, classifier, credentials, auth-json, permission-denied]
triggers:
  - "Bash 命令里 cat auth.json / 打印 API key 或 token 文件被拒，Reason: [Credential Materialization]（失败信号）"
  - "排查 codex / claude 配置时需要读 ~/.codex/auth.json 这类凭据文件"
  - "被分类器拒后怀疑命令写错、想原样重试同一条读凭据命令（失败信号：整条命令没执行过）"
  - "规划把凭据文件内容带进工具输出 / transcript 的操作，想先知道会不会被拦"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:43ab4588-4cb1-41ac-a718-a8eda90ba2fa
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [mask-secrets-when-reading-config]
---

# 读凭据文件会被 Claude Code 分类器判为 [Credential Materialization] 直接拒绝，整条命令不执行

## 主张

Claude Code auto 模式下，命令里包含 `cat ~/.codex/auth.json`（打印凭据文件）时，会被 auto mode classifier
整条拒绝：`Permission for this action was denied by the Claude Code auto mode classifier. Reason: [Credential Materialization]`。
这是策略拒绝而非命令/路径写错——命令不会执行、没有其它输出，原样重试也不会通过。
需要凭据文件里的信息时，不要把明文送进 Bash 输出通道：按 `mask-secrets-when-reading-config` 的做法打码读取或只取非敏感字段，
或把需要凭据的操作交人工处理。

## 为什么

Bash 工具的参数与输出都会进入 transcript / harness 日志通道；分类器把"读取本机凭据文件内容"单列成一类动作
（reason 串 `[Credential Materialization]`），与数据外发类（`[Data Exfiltration]`）、凭据探索类（`[Credential Exploration]`）区分。
认出这个 reason 串，才能把"被策略拦"与"命令报错"分开，不在错误的修复方向上反复改命令。

## 证据（本会话切片，命令 ↔ 结果）

- 命令（切片原样，尾部截断）：`cd ~/.codex && echo "=== full listing (rest) ==="; ls -la | tail -15; echo; echo "=== auth.json ==="; cat auth.json; echo; echo "=== log dir ==="; ls ...`
- 结果：`✗ Permission for this action was denied by the Claude Code auto mode classifier. Reason: [Credential Materialization] The ...`
  —— 除这条拒绝外无任何命令输出，即整条命令未执行。
- 同一会话里不带凭据读取的检查（`ls`、`sqlite3`、`strings`、`codex ...`）都正常执行，说明拒绝是针对凭据读取这一动作形态。

## 边界 / 反例

- 单次观测：只验证了"带 `cat auth.json` 的复合命令被拒"这一事实，**没有验证任何绕法**（打码读、按字节读、分字段读是否也会被拦均未测）。
- reason 串与 Claude Code 版本/策略相关，别当成稳定错误码；识别特征优先看 `denied by the Claude Code auto mode classifier` + `Reason: [...]`。
- 拒绝是"动作形态"级的，不代表文件不可读或不存在；别据此断言 auth.json 缺失/损坏。

## 失败信号（未来命中即该想起本条）

- 工具结果只有一行 `Permission for this action was denied by the Claude Code auto mode classifier`，命令零输出；
- reason 里出现 `[Credential Materialization]` → 先摘出凭据读取片段，不要原样重试整条命令。
