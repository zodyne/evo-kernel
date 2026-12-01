---
id: node-fetch-honors-proxy-only-with-node-use-env-proxy
type: lesson
status: candidate
scope: global
domain: nodejs
tags: [nodejs, fetch, undici, https-proxy, env-proxy]
triggers:
  - "Node 脚本/服务设了 HTTPS_PROXY，但请求仍直连（失败信号：代理日志没有请求）"
  - "用死端口代理做探针，Node fetch 却返回 200 而不是 502"
  - "Node 26 内置 fetch/undici 是否读 HTTPS_PROXY / 要不要 NODE_USE_ENV_PROXY=1"
  - "排查 Node 出站代理不生效，准备改代码前先做 env 代理 A/B"
created: 2026-10-24
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:f97d1200-9c8a-416a-9900-a64aa7612d93
last_verified: 2026-10-24
superseded_by: null
schema_version: 1
related: [proxy-no-proxy-gap-enumerate-all-consumers, undici-connect-timeout-10s-vs-funnel-handshake]
---

# Node 26 内置 fetch 默认不读 HTTPS_PROXY：要显式 NODE_USE_ENV_PROXY=1

**主张**：Node 26.7.0 的内置 `fetch`/undici 默认**不**使用 `HTTPS_PROXY` 环境变量。把 `HTTPS_PROXY` 指向一个死端口时，dispatcher 仍拿到上游的 `{"id":"resp_..."}`（请求直连成功）；同一探针加上 `NODE_USE_ENV_PROXY=1` 后，才按预期得到 `http 502`。要让 Node 进程遵循环境代理，显式设置 `NODE_USE_ENV_PROXY=1`，并用「死代理应得 502」的 A/B 验证，而不是只看 env 里有没有 `HTTPS_PROXY`。

**为什么**：环境里存在 `HTTPS_PROXY` 不等于运行时真的用了它；如果只检查 env，就会把「直连成功」误判成「代理链路正常」。死代理是一个可判定的负对照：走代理必然 502，直连则可能 200。

**证据（切片命令 ↔ 结果）**：
- `node --version` → `v26.7.0`。
- 第一次 T2 探针（`HTTPS_PROXY` 指向死端口，期望 502）：`== T2 proxy honored? (HTTPS_PROXY -> dead port; expect 502) == {"id":"resp_0d253213d90ab3e8016adb5c5f...`（拿到上游响应，说明代理没被使用）。
- 第二次显式探针：`dead proxy + NODE_USE_ENV_PROXY=1 (expect 502) -> http 502 2026-10-23T13:09:29.191Z pid=75138 POST /v1/messages model=gp...`。

**边界 / 反例**：
- 只在本机 Node 26.7.0 + 该 dispatcher 的 `fetch` 路径上做了 A/B；其他 Node 版本、其他 HTTP 客户端（axios/undici 显式 ProxyAgent 等）未验证。
- 第一次探针的完整命令在切片里被截断，无法确认它是否还改过别的代理相关 env；能确定的是两次探针的差别包含 `NODE_USE_ENV_PROXY=1`，且结果从直连成功变成 502。
- 502 是「代理不可达」的预期结果，不代表目标上游本身不可用；不要拿这个 502 判断网关故障。
