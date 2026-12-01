---
id: brew-search-empty-try-renamed-formula
type: lesson
status: candidate
scope: global
domain: macos-tooling
tags: [homebrew, brew-search, formula-name, rename, macos]
triggers:
  - "brew search /<项目名>/ 零结果，准备判定这个软件没有 Homebrew 包"
  - "项目改过名，或 formula 名与上游仓库名不一致"
  - "brew search 只打印 `== <名字>` 标题行、下面没有任何条目（失败信号）"
  - "批量核对一批开源软件有没有 brew 包时只按一个名字搜"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b8c8ad00-2f1d-47f7-9c2c-817b2a3f7f47
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [github-wrong-owner-path-silent-not-found]
---

# `brew search` 对旧名零命中不等于没打包：换项目当前名再查

**主张**：`brew search /<名字>/` 的空结果只能证明「这个字符串当前没有命中」，不能证明「这个软件没有 Homebrew 包」。本会话里 `/minetest/` 只回显标题行、没有任何 formula，而 `luanti` 能查到 `5.17.0`；按旧名做存在性判据会把有包的项目漏掉。

**为什么**：formula 名会随项目改名、打包习惯或 formula/cask 归类而变化，旧名不一定保留 alias。批量可用性审计如果对每个候选用一个固定名字搜一次，空结果就会被误当成「无包」，后续结论（推荐列表、可安装数）随之偏小。正确做法是零命中后换项目当前名、上游仓库名或安装文档里写的 `brew install <name>` 再查一次，再决定「没有」。

**证据（会话切片命令 ↔ 结果）**：
- `for f in luanti minetest angband nethack gzdoom freedoom openxcom; do echo "== $f"; brew search "/$f/" ...; done`
  输出：`== luanti` 下一行 `luanti`；紧接 `== minetest` 后直接是 `== angband`，**minetest 零条目**。
- 同一会话后续：`brew info luanti` → `==> luanti (Luanti): 5.17.0,12.3 Voxel game-creation platform https://www.luanti.org/ Not installed`。

**边界 / 反例**：
- 切片没有展示项目改名的过程，也没有验证 `brew install luanti` 真能装上；本条只主张「零命中后要换名复查」，不主张 minetest 与 luanti 的对应关系已被本会话证明。
- 零命中也可能来自 tap 未启用、搜索词写错或 formula 只在 cask 里；换名复查仍失败时，还要用 `brew search /<更短关键词>/` 或上游安装文档交叉确认。
- `luanti` 输出里的 `Not installed` 只表示本机未安装，不是「不可用」。
