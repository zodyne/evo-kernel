---
id: residue-cleanup-runtime-vs-data-vs-references
type: lesson
status: candidate
scope: global
domain: macos
tags: [cleanup, uninstall, hermes, scope, launchd, dotfiles, references]
triggers:
  - "用户说『清理本机关于 X 的配置残留』，但没说卸载或以后不再用"
  - "扫描发现 ~/.<tool> 占几个 GB、里面有 sessions/logs/.env，想直接 rm -rf 整目录"
  - "grep 到别的工具/项目里对 X 的引用（bridge 脚本、ssh config 注释、独立仓库），拿不准算不算残留"
  - "清理收尾要写报告：删了什么、保留了什么、为什么保留（失败信号：只列删除项）"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:8ceb1bec-aa5b-48f4-bfdc-169fcb5afa39
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [launchctl-list-print-diagnose-job, retired-service-leaves-dangling-monitor-probe]
---

# 「清理配置残留」先把扫描结果分三类：运行时该退役，数据与他处引用不是残留

## 主张

用户说"清理某工具的配置残留"时，先把扫描命中项分成三类再动手：

1. **运行时**（`~/Library/LaunchAgents/*.plist`、`~/.local/bin` 里的 wrapper、在跑的进程）——这是要退役的；
2. **数据**（`~/.hermes` 下的 sessions/logs/agent-hooks/`.env`，本机 2.2GB）——不是"残留"，默认保留；
3. **他处引用**（别的工具或项目里提到该工具的地方：`~/.codex/*-bridge.py` 的说明、`~/.ssh/config` 的注释、
   `~/Dev/hermes-custom-ui` 这类独立仓库）——不是残留，改/删它会打断与该工具无关的链路。

只删第 1 类；第 2、3 类原样留着并在报告里说明"为什么留"，才算做对了范围。

## 为什么

"残留"在用户口里通常指"我不再用它了，别让它占着入口"，而扫描命中的绝大多数是**数据和他人的依赖**：
`~/.hermes` 是 2.2GB 的历史会话/日志与 `.env` 密钥，删掉不可恢复；`deepseek-bridge.py` 里写着
"Hermes config.yaml → custom_providers"，说明另一条工具链在读它的配置；`~/.ssh/config` 第 1 行只是
"Hermes 建立过这个文件"的注释；`~/Dev/hermes-custom-ui` 是一个独立项目（还带着要跨升级重放的 patch）。
把这些一起"清掉"就是在做用户没要求的卸载，且直接破坏其它工具。

## 证据（本会话命令 ↔ 结果）

- 规模：`ls -la ~`（同一条命令里还有 `du -sh ~/.hermes`）→ `.hermes` 目录 83 个条目、`total 2257728`（≈2.2GB），
  另有 `~/hermes-backup-2026-08-11-153813.zip` 52MB。
- 他处引用（都被保留、未改）：
  - `grep -n -i -B2 -A4 hermes ~/.ssh/config` → `1:# SSH client config — 由 Hermes 于 2026-08-26 建立（此前不存在）`；
  - `grep -n -i hermes ~/.codex/glm-codex-bridge.py ~/.codex/deepseek-bridge.py` →
    `deepseek-bridge.py:15: 3. Hermes config.yaml → custom_providers.deepseek-i...`；
  - `ls -d ~/Dev/*hermes*` → `/Users/zodyne/Dev/hermes-custom-ui`（独立项目，目录 16 条目）。
- 实际删除面只有运行时：2 个 `ai.hermes.*.plist` + 3 个 `~/.local/bin/hermes{,-acp,-agent}`；
  删除前已 `cp` 到 `~/.hermes/retired-runtime-20261027/` 并写了 README；`~/.hermes` 数据与上述引用全部保留。
- 末条 assistant 总结："已按「退役运行时、保留数据」执行完毕"。

## 边界 / 反例

- 本会话**没有**验证"删掉 `~/.hermes/.env` 后 codex 桥接会不会断"——只看到 bridge 脚本文档里指向 hermes
  `config.yaml`；引用是否仍活，删前要逐个读代码或 `test -e` 确认，不要靠 grep 到一行就断言依赖。
- 引用也可能是死链（注释、历史文档）：保留的成本只是几个字节，误删的成本是别人的工具链，判断倾向应是"留"。
- 若用户明确说"卸载/以后不用了"，第 2 类才进入删除范围，且仍应先导出 `.env` 里的键、备份数据再删。
- 数据区里的退役归档目录（`~/.hermes/retired-runtime-<date>/`）会随数据一起留下；要连数据一起删时必须先挪出。

## 失败信号（未来命中即该想起本条）

- 清理报告只写"已删除 N 处"，没有一节说明"哪些看起来像残留但刻意保留、理由是什么"。
- 为了"干净"把 `~/.<tool>` 整目录删掉，随后别的工具报缺 key / 缺配置。
- 把 grep 到的注释、bridge 脚本说明当成残留一起改掉，收尾才发现那条链路本来是好的。
