---
id: codex-temp-codexhome-ab-test
type: lesson
status: candidate
scope: global
domain: llm-tooling
tags: [codex, codex-home, config-toml, ab-test, isolation]
triggers:
  - "要验证 codex config.toml 里某个实验开关（responses_websockets_v2 等），但不想改真配置"
  - "codex 行为时好时坏，需要只差一个开关的对照臂（失败信号：两臂环境已经不同）"
  - "想在不动 ~/.codex 的前提下试第三方 base_url / 模型名 / 传输方式"
  - "改完 codex 配置后想快速回滚到对照状态"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:02047a06-f0a9-4258-80f8-a270d8572ad3
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [codex-wire-capture-via-local-logging-proxy, codex-profile-env-key-must-be-exported]
---

# codex 配置 A/B 用临时 `CODEX_HOME`：复制 auth.json + 改过的 config.toml 即可跑，别动真 home

**主张**：验证 codex 的 config.toml 开关（本会话是 `responses_websockets_v2`）时，
建一个临时目录，把 `~/.codex/auth.json` 和改过的 `config.toml` 复制进去，
用 `CODEX_HOME=<tmp> codex exec ...` 跑即可；真实的 `~/.codex/config.toml` 不用改。
两个对照臂（开/关同一开关）可以用两个临时 home 并存，随时切换。

**为什么**：直接改真实 config 会让"实验失败"和"日常环境被改坏"混在一起，也没有干净的回退点；
临时 home 让两臂只差目标开关，且失败时不影响真实会话。

**证据（本会话命令 ↔ 结果）**：
- 建隔离 home 并只改一个开关：
  `mkdir -p /tmp/codexhome && cp ~/.codex/auth.json /tmp/codexhome/` + python 替换 `responses_websockets_v2 = true` → `false`
  → `written; has ws off: True`
- 用隔离 home 跑通：`CODEX_HOME=/tmp/codexhome codex exec --skip-git-repo-check "reply with the single word: pong"`
  → `exit=0`，输出里是正常启动横幅（不是鉴权/配置错误）。
- 同一手法复用到另外两臂：`/tmp/codexhome3`（WS 开，做 direct/proxy 对照）、
  `/tmp/codexhome_fake`（`fake provider base_url set`，指向本机 18080 假服务）。

**边界 / 反例**：
- 只验证了 `auth.json` + `config.toml` 两个文件足以让 `codex exec` 跑起来；
  session、log、plugins、app-server daemon 状态仍留在真实 home（本会话 `ps aux` 里就有 app-server-daemon 在跑），
  所以隔离 home 与真实 home 并非完全等价，行为差异不能全归因于被测开关。
- 只有需要真实鉴权时才要复制 auth.json；只测本地 fake provider 可以不复制。
- 临时 home 里的 config 是**拷贝**：真实 config 后续改动不会同步进去，别拿旧拷贝下结论。
- 用完清理；不要把 `CODEX_HOME` 指向真实 `~/.codex` 做实验。

**失败信号（未来命中即该想起本条）**：
准备 `vim ~/.codex/config.toml` 只为试一个开关；或对照实验做完发现说不清"两臂到底差了什么"。
