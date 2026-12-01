---
id: gitignore-refactor-verify-ignored-set
type: lesson
status: candidate
scope: global
domain: git
tags: [git, gitignore, refactoring, ignored-set, verification]
triggers:
  - "把子目录 .gitignore 的规则上移/合并到根 .gitignore，或重写忽略规则"
  - "重构 .gitignore 后要证明『被忽略的文件集合』没有变化"
  - "git status --ignored 显示一批已跟踪文件又被忽略规则命中（失败信号：规则与已跟踪内容错位）"
  - "多处 .gitignore 规则重叠，想安全清理"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
related: [git-add-a-verify-staged-catches-gitignore-gaps]
---

# 重构 .gitignore 用「忽略集合快照对比」验收：集合必须不变、tracked-but-ignored 应归零

## 主张（一句话）

合并/上移 .gitignore 规则时，先对 `git status --ignored --porcelain -uall` 的结果做快照，改完再取一次做集合比对：忽略集合逐条相同才说明覆盖没变；同时「已被跟踪但又被忽略规则命中」的文件数应归零（本会话从 110 降到 0）。这两个数就是规则整理的机械验收闸门。

## 为什么

`.gitignore` 只对未跟踪文件生效，对已跟踪文件不产生任何效果；因此 tracked-but-ignored 条目说明忽略规则与仓库实际内容错位（规则重复、路径写错、留在了不该在的子目录），只是噪声不是保护。而合并规则最容易出的事故是把某条覆盖弄丢或弄宽，快照集合的 diff 能逐一抓住。

## 证据（切片命令 ↔ 结果）

- 改动前存快照：`git status --ignored --porcelain -uall … > scratchpad/ign_before`（结果指向 `… scratchpad/ign_before`）。
- 改根 `.gitignore` 合并 AWR2x44P 构建产物规则后：`ignored set: IDENTICAL   tracked-but-ignored set: IDENTICAL`（附 `ignored: awr2e44p-main/x.appimage` 之类 spot check）。
- 再清理 `awr2e44p-main/.gitignore` 后：`ignored set diff vs before:   (identical)   tracked-but-ignored now:        0 (was 110)   not ignored: awr2e44p-main/common/…`。

## 边界 / 反例

- 如果本次就是有意改变忽略范围（新增要排除的产物目录），集合允许不同；此时逐条 review 新增/消失项，不要强求 identical。
- 快照要在同一时刻、同一工作区状态下取；期间有构建产物生成会污染对比。
- `git status --ignored -uall` 的行数可能很大，用文件快照 + diff，不要肉眼比对。
