---
id: gh-json-field-names-differ-per-subcommand
type: lesson
status: candidate
scope: global
domain: tooling
tags: [gh, github-cli, json, field-names]
triggers:
  - "用 gh search repos / gh repo view 的 --json 取 star 数、描述等仓库元数据"
  - "gh 报 Unknown JSON field: ...（失败信号：字段名是凭另一个子命令猜的）"
  - "批量调研 GitHub 仓库，循环里对不同 gh 子命令复用同一套 --json 字段名"
  - "准备把 --json 字段名当成全局统一的一套来写脚本"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:0be058a1-9c81-446f-b5c3-35c86f4c864f
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
---

# `gh --json` 字段名按子命令各自定义：报 Unknown JSON field 时照抄报错里的 Available fields

**主张**：`gh` 的 `--json` 字段名不是全局统一的一套，不同子命令有各自的字段表（本会话里 `search repos` 用复数 `stargazersCount`，换一条按仓库查询的命令后同一个名字又被拒）。遇到 `Unknown JSON field` 不要拿另一个子命令的写法再猜一次，直接读报错附带的 `Available fields` 列表并从中取值。

**为什么**：`--json` 由各子命令自己声明可序列化字段，所以同一个概念在不同子命令下可能拼写不同；而报错信息会把该子命令的完整可用字段表打出来，照抄即可一次改对。本会话第一次用 `stargazerCount`（少一个 s）查询，报错并列出 `createdAt / defaultBranch / description / forksCount / fullName ...`；改成 `stargazersCount` 后同一类查询不再报字段错误并返回了仓库 JSON。

**证据（会话切片命令 ↔ 结果）**：
- `gh search repos "RADAR-Perception-for-Dynamic-Obstacle-Avoidance" --limit 5 --json fullName,url,stargazerCount,description`
  → `Unknown JSON field: "stargazerCount" Available fields:   createdAt   defaultBranch   description   forksCount   fullName`
- 同一下载/检索循环里改用 `--json fullName,url,stargazersCount,description,pushedAt` 后，输出不再出现字段错误，返回了仓库对象（`[{"description":"pkg for mmwave radar based on ouster Lidar pkg","fullName":"Deep245/mrs_sim_mmwave_radar",...}]`）。
- 同一批仓库换另一条按仓库查询的命令、仍带 `stargazersCount`：`== presenseradar/openradar Unknown JSON field: "stargazersCount" Available fields:   archivedAt ...` —— 同一个字段名在另一个子命令下被拒，且可用字段表换成了以 `archivedAt` 开头的一套。

**边界 / 反例**：
- 本会话只实测了 `search repos` 与一条按仓库查询的命令；其它子命令的字段名同样以各自报错里的 `Available fields` 为准，不要从这两条外推。
- 切片里 `Available fields` 被 `head` 截断，只看到列表开头几项，不代表全集只有这些；要完整列表就去掉截断重跑一次。
- 字段名正确不等于查询有结果：本例改正后有一条查询仍返回 `[]`（关键词过窄/无匹配），不要把空结果误判成字段名又错了。
