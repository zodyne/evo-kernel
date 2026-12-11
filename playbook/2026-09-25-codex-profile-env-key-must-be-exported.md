---
id: codex-profile-env-key-must-be-exported
type: lesson
status: validated
scope: global
domain: codex-cli
tags: [codex, profile, env-key, api-key, dotenv, zsh]
triggers:
  - "codex -p <profile> 起不来或报无凭据（失败信号：profile 里已配 env_key）"
  - "API key 写在 ~/.hermes/.env，但 codex 读不到"
  - "要在登录 shell 里核实某个 env var 到底有没有导出"
  - "把 key 放进 dotenv 文件就当环境已配置（失败信号：误判）"
created: 2026-09-25
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:54b04891-6e0b-441b-ad9c-7019e8ec2ad9
last_verified: 2026-09-25
superseded_by: null
schema_version: 1
related: [load-api-key-from-zshrc-subshell]
---

# `codex -p` 的 env_key 必须由 shell 导出，dotenv 文件不算

**主张**：`codex -p <name>` 只是把 `$CODEX_HOME/<name>.config.toml` 叠进配置；env_key 指向的环境变量必须由调用它的 shell 显式导出。dotenv 文件（如 `~/.hermes/.env`）既不会被 codex 读取，也不会被 zsh 自动加载——本会话三个 zsh 启动文件里都没有 `NOVASKY_API_KEY`。核实方法：`zsh -lic 'test -n "$VAR" …'`。

## 证据（命令 ↔ 结果）

- `codex exec --help` → `-p, --profile <CONFIG_PROFILE_V2>  Layer $CODEX_HOME/<name>.config.toml on…`
- `KEY=$(grep -m1 '^NOVASKY_API_KEY=' ~/.hermes/.env …)` → `key_len=51`（key 确实在 dotenv 里）
- `zsh -lic 'test -n "$NOVASKY_API_KEY" && … || …'` → `zshrc 未导出 —— 需自行 export`、`三个 zsh 启动文件里都没有 NOVASKY_API_KEY`

## 边界

- 本机观测；不要据此推断 codex 会读 dotenv（它不读）。
- 临时跑法（会话内实际用的）：`export NOVASKY_API_KEY=$(grep -m1 '^NOVASKY_API_KEY=' ~/.hermes/.env | cut -d= -f2-)` 后再 `codex -p`。
- 与 `load-api-key-from-zshrc-subshell` 互补：那条是 key 在 zshrc、非交互 shell 没 source；这条是 key 只在 dotenv、连登录 shell 都没有。
