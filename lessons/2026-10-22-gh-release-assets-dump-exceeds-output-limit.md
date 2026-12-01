---
id: gh-release-assets-dump-exceeds-output-limit
type: lesson
status: candidate
scope: global
domain: tooling
tags: [github-cli, release-assets, jq, output-limit, macos]
triggers:
  - "用 gh release view --json assets 批量核对仓库有没有 macOS 安装包"
  - "工具结果只剩 <persisted-output> Output too large ...（失败信号：资产列表没进上下文）"
  - "release 资产很多的仓库（游戏 / 桌面应用）要筛 mac / dmg / zip 文件名"
  - "同一批仓库里有的返回资产、有的整条被转存，无法逐项比较"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b8c8ad00-2f1d-47f7-9c2c-817b2a3f7f47
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [python-print-whole-file-persisted-output]
---

# `gh release view --json assets` 全量列名会撞输出上限：先在 jq 里按平台过滤

**主张**：对 release 资产多的仓库，即使 `jq` 已经把每个 asset 压成「只要 name」，一次输出仍可能超过工具结果上限。本会话对 Thrive 执行 `gh release view --json tagName,publishedAt,assets` 后得到 **45KB 的 `<persisted-output>`**，资产名没有进入上下文；批量核查 macOS 包时应先在 `jq` 里 `select(test("mac|darwin|osx|dmg";"i"))` 再输出。

**为什么**：资产多的项目会把每个平台、架构、打包格式各列一条（Android/Linux/Windows/macOS、debug/release、AppImage/zip/tar.gz…），只取 name 也仍是几十 KB。超过上限后工具把整段落到磁盘，上下文里只剩一行「Output too large」提示；如果脚本按「返回里有没有 assets 名」逐仓比较，这个仓库就会被当成缺数据，而不是「输出被截断」。

**证据（会话切片命令 ↔ 结果）**：
- `echo '--- thrive ---'; gh release view --repo Revolutionary-Games/Thrive --json tagName,publishedAt,assets --jq '{tag:.tagName,date:.publishedAt,assets:[.assets[].name]}'`
  结果：`<persisted-output> Output too large (45KB). Full output saved to: /Users/zodyne/.claude/projects/-Users-zodyne/b8c8ad00-...`
- 同一批里资产较少的仓库能直接回显，例如 OpenMW 的 `{"assets":["openmw-0.51.0-Linux-64Bit-debug.tar.gz",...,"OpenMW-0.51.0-mac..."]}`——说明问题随资产数量出现，不是 `gh` 命令本身不可用。

**边界 / 反例**：
- 只观测到 Thrive 这一例 45KB；不同 harness/模型的单条输出上限不同，不能把 45KB 当成通用阈值。
- 切片没有执行过滤后的命令，`select(test(...))` 只是按失败机理给出的改法，**未在本会话验证**；过滤词要按目标仓库实际命名调整（有的写 `macOS`、有的写 `osx`、`darwin`、`universal`）。
- 被转存不等于数据丢失：完整内容还在 `<persisted-output>` 指向的文件里，可以事后读取；但靠上下文直接比较多仓时不能假装它已返回。
