---
id: hermes-reinstall-wipes-env-keys-export-first
type: lesson
status: validated
scope: global
domain: llm-tooling
tags: [hermes, reinstall, credentials, dotenv, backup]
triggers:
  - "准备 rm -rf ~/.hermes 做全新重装"
  - "重装后 hermes 报无凭据 / 模型 401，~/.hermes/.env 里 key 行不见了（失败信号）"
  - "要把 ~/.hermes/.env 里的多个 API key 迁到新安装"
  - "重装前想确认哪些东西安装器不会从旧配置恢复"
  - "新装的 ~/.hermes/.env 很大，但 rg '^[A-Z_]*KEY=' 一条都没命中（失败信号）"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: [codex-profile-env-key-must-be-exported, mask-secrets-when-reading-config]
---

# `rm -rf ~/.hermes` 会连 `.env` 里的 key 一起删；先从 `~/.hermes` 外留一份再重装

**主张**：hermes 全新重装的代价包含 `~/.hermes/.env` 里所有未注释的 key，安装器不会从旧目录恢复它们。删之前先把需要的 key 行导出到 `~/.hermes` 之外的 `umask 077` 文件，装完再追加回新 `.env` 并 `chmod 600`。本次实测：删前导出 4 个 key；装完新 `.env`（28180 B，模板形态）里 `rg -n '^(NOVASKY_API_KEY|GLM_API_KEY)='` 返回 `no uncommented keys present`；手工回填后这两行落在第 563/564 行。

**为什么**：`.env` 是数据目录的一部分，`rm -rf ~/.hermes` 与“卸载程序本体”不是一回事；安装器只负责生成一份新的模板 `.env`，没有旧文件可读，所以 key 必然是空。判断“装完了”时如果不查 key 是否为空，会在第一次真调用时才炸（401/无凭据）。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ umask 077; out=/tmp/hermes-credentials-20261027.env; : > "$out"; for k in NOVASKY_API_KEY GLM_API_KEY KIMI_API_KEY GPTEAMS_API_KEY; do line=$(rg -N "^${k}=" ~/.hermes/.env) ...` → `keys captured: 4 NOVASKY_API_KEY GLM_API_KEY KIMI_API_KEY GPTEAMS_API_KEY`。
- `$ rm -rf ~/.hermes && echo "deleted"; ls -d ~/.hermes 2>/dev/null || echo "~/.hermes gone"` → `deleted` / `~/.hermes gone`。
- 重装完成后：`$ rg -n '^(NOVASKY_API_KEY|GLM_API_KEY)=' ~/.hermes/.env` → `no uncommented keys present`。
- `$ umask 077; for k in NOVASKY_API_KEY GLM_API_KEY; do rg -N "^${k}=" /tmp/hermes-credentials-20261027.env; done >> ~/.hermes/.env; chmod 600 ~/.hermes/.env` → `=== keys now in .env === 563:NOVASKY_API_KEY=<redacted> 564:GLM_API_KEY=<redacted>`。

**边界 / 反例**：

- 导出时抓了 4 个 key，回填只挑了 NOVASKY / GLM 两个；另外两个（KIMI / GPTEAMS）在新 `.env` 里是否恢复，切片里没有核对命令——这是本条自己示范的反例：备份全量、恢复却按需，容易留下“看起来装好了、某个 provider 静默没凭据”的坑。
- 导出文件放在 `/tmp` 且 600 权限，用完即删（本次 `temp credentials file removed`）；不要把明文 key 写进仓库或会话记录（见 `mask-secrets-when-reading-config`）。
- 若旧 `.env` 依赖环境变量注入而非文件内容，本条不适用；判断依据是 key 行确实在 `~/.hermes/.env` 里。
