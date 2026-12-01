---
id: hermes-installer-declined-packages-persisted
type: lesson
status: candidate
scope: global
domain: llm-tooling
tags: [hermes, installer, optional-packages, browser, cua-driver]
triggers:
  - "hermes 安装器带 --skip-browser / --skip-cua 跑过一次，之后重装仍不装 agent-browser / cua-driver（失败信号）"
  - "~/.hermes/tools 下缺 agent-browser / chromium / cua-driver，但安装器显示安装完成"
  - "想反悔安装器的可选包选择：上次跳过的包这次要装回来"
  - "要在 ~/.hermes/installs/<id>/ 下找 hermes 安装器持久化的状态"
  - "重装后 hermes doctor 里 browser/computer_use 相关能力还是缺（失败信号）"
created: 2026-10-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:32ee45cd-5448-45de-bba1-08a8290736fe
last_verified: 2026-10-28
superseded_by: null
schema_version: 1
related: []
---

# hermes 安装器把 `--skip-*` 的选择落进 `~/.hermes/installs/<id>/declined-packages.json`，删掉它才会装回

**主张**：hermes 安装器的“这次不要哪些可选包”不是一次性命令行参数，而是持久化写到 `~/.hermes/installs/<install-id>/declined-packages.json`。本次带 `--skip-browser --skip-c<ua>` 跑过一次后，该文件内容为 `{"schema": 1, "declined": ["agent-browser", "cua-driver"]}`；之后 `rm -f` 这份 declined 记录再跑同一条安装命令，`~/.hermes/tools` 下才出现 `agent-browser-0.26.0-darwin-arm64`、`chromium-1208`、`cua-driver-0.21.0-darwin-arm64`。要在重装时把这些能力装回来，先检查并清掉这个文件，而不是反复调 `--skip-*` 参数。

**为什么**：`skip` 语义是“declined（拒绝）”，不是“本轮忽略”；安装器把它当成用户决定记在 install-id 目录下，下次同一个 install-id 继续沿用。所以“我这次没带 skip 了，为什么还是不装”是一个会反复踩的坑——判断依据在文件里，不在命令行里。

**证据（本会话切片，命令 ↔ 结果）**：

- `$ UV_HTTP_TIMEOUT=600 HERMES_REPO_URL=git@github.com:NousResearch/hermes-agent.git bash /tmp/hermes-install.sh --non-interactive --skip-browser --skip-c<ua>`（带 skip 跑过）。
- 随后 kill 安装器并检查：`=== declined record === /Users/zodyne/.hermes/installs/46f5f64b2a7d82a5/declined-packages.json`。
- `$ cat ~/.hermes/installs/46f5f64b2a7d82a5/declined-packages.json` → `{ "schema": 1, "declined": [ "agent-browser", "cua-driver" ] }`（77 B，`-rw-------`）。
- `$ rm -f ~/.hermes/installs/46f5f64b2a7d82a5/declined-packages.json && echo "declined record cleared"; UV_HTTP_TIMEOUT=600 HERMES_REPO_URL=... bash /tmp/hermes-install.sh --non-interactive` → 该轮跑完后 `$ ls ~/.hermes/tools | rg -i 'chrom|browser|cua'` → `agent-browser-0.26.0-darwin-arm64` / `chromium-1208` / `cua-driver-0.21.0-darwin-arm64`。

**边界 / 反例**：

- 本次没有在“保留 declined 文件”的条件下跑一次不带 `--skip-*` 的命令，因此“文件存在就必然跳过”是机制推断；直接证据是：带 skip 的那轮之后文件里恰好是这两个包，删掉文件重跑后两个包都装上了。
- `installs/<id>` 是按安装实例哈希命名的（本次 `46f5f64b2a7d82a5`）；换机器/换 HOME 后 id 会变，不能把路径写死。
- 本次只覆盖 `agent-browser` 与 `cua-driver` 两个包；其它被 decline 的可选包是否存在同类文件未验证。
