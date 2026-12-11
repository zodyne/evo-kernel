---
id: rex-ssh-transport-needs-remote-rex
type: lesson
status: validated
scope: global
domain: remote-access
tags: [rex, ssh, remote-host, transport, path, windows]
triggers:
  - "`rex -S ssh://<host> ...` 报 Error: rex was not found on <host>, which looks like a Windows machine（失败信号）"
  - "ssh 已经能登进远端，想直接用 rex 在那台机上开 session / 跑命令，省掉手写 ssh 包装"
  - "以为 rex 的 ssh host 是 ssh 的替代品，连上就能用"
  - "远端 `where rex` 为空、PowerShell 里 REX_INSTALLED=False，却还在调 rex session ls / rex cp"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23433-b91c-7591-9f39-a6accae09a02
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [rex-windows-no-public-installer-beta-gate, rex-cli-no-version-flag]
---

# `rex -S ssh://<host>` 只是把 rex 客户端命令送到远端跑：远端 PATH 上没有 rex 就直接失败，ssh 通 ≠ 可用

## 主张

rex 的 ssh transport 不是"用 ssh 当通道替我执行任意命令"，而是"通过 ssh 到远端调用**远端自己的 rex**"。所以远端必须装好 rex（Windows 上是 Rex Server）且它在 PATH 上；否则任何落到远端的子命令都返回
`Error: rex was not found on <host>, which looks like a Windows machine: either Rex is not installed there, or its folder is not in PATH`。
诊断顺序应是：先确认远端有 rex（`where rex` / PATH 里有没有），再谈 rex 的 session/hosts 功能；rex 不会替你部署远端 server。

## 为什么

把 rex 当成"更聪明的 ssh"会让人在错误的层排障——去查本地 `rex hosts`、hosts 配置、版本、key，而真因是远端根本没这个二进制。报错文本本身已经把两种可能写清楚了（没装 / 不在 PATH），照着它查一步就能定案；忽略它则会连续试 `session ls`、`hosts ls`、`rex server install` 之类无关动作。

## 证据（切片命令 ↔ 结果）

- `cd /tmp && rex -S ssh://afm761-win session ls --json`
  → `Error: rex was not found on afm761-win, which looks like a Windows machine: either Rex is not installed there, or its fo…`（rc 非 0）。
- 同一台的 ssh 通道是好的：`ssh afm761-win hostname` → `DESKTOP-37097I7 rc=0`。
- 远端确认没装：`ssh afm761-win 'cmd /c "where rex & where rex.exe …"'` → 两次"找不到文件"；PowerShell 探针 → `PATH=C:\Program Files\OpenSSH;C:\Python314\Scripts\…`、`REX_INSTALLED=False`。
- 本地 rex 正常，排除"本机装坏"：`rex version` → `rex 0.1.0-preview.25 commit b070aae… api: revision 24`；`rex hosts list --json`、`rex hosts check` 均有正常输出。

## 边界 / 反例

- 这条只覆盖"远端没装 rex"这一种失败；远端装了但不在 PATH（Windows 尤其常见，User PATH 与 ssh 会话 PATH 不一致）报同一句话，处理方式是把 rex 目录加进远端 PATH 或用绝对路径调用。
- Windows 远端要先解决"怎么拿到 Rex Server"的准入问题（见 related 的 beta 门禁条目），且它的安装/服务化是独立一步（`rex server install` / Windows 服务），不在 ssh transport 里自动完成。
- 本次未验证"远端装好 rex 后 `-S ssh://` 是否即刻可用"，本条不对此下结论。
