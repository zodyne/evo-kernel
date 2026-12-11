---
id: sibling-clone-merge-by-ancestry-containment
type: lesson
status: validated
scope: global
domain: git
tags: [git, clone, merge-base, consolidation, ancestry, multi-repo]
triggers:
  - "要把 ~/Dev 下同项目的多个克隆（xxx、xxx_pre_merge、xxx_old）收拢成一个目录"
  - "目录名或修改时间暗示某份克隆更旧，准备直接丢掉它（失败信号：没验证它是否被另一棵包含）"
  - "两个克隆指向同一远端，但不确定哪个包含另一个的提交"
  - "整合后发现某个克隆里的提交/分支在保留树里找不到（失败信号）"
  - "合并同项目多份工作副本前，要决定哪棵当主副本"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2597f-4d36-7783-858f-df13ad386c86
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [cross-session-sibling-clone-identity-check, branch-lineage-before-embedded-deployment, restructure-request-diagnose-load-bearing-first]
---

# 合并同项目多个克隆前，用 merge-base --is-ancestor 证明谁包含谁，别按目录名挑主副本

**主张**：收拢 `libsuc221`、`libsuc221_pre_merge`、`libucm221` 等多份同项目工作副本（克隆/工作区）时，主副本应由提交包含关系决定：对候选跑 `git -C <dir> merge-base --is-ancestor <shaA> HEAD`（必要时双向 + `git log A..B`），确认 A 的 HEAD 已在 B 里才可弃 A。本次看似"合并前"的 `libsuc221_pre_merge`，实测包含 `libsuc221` 的 HEAD `707eee72`；按名字/修改时间排序挑主副本，会把它当旧树丢掉。

**为什么**：目录名只描述创建动机，不描述谱系。两棵克隆可能各有独有提交（互不包含），此时必须两边都保留/合并，不能二选一；ancestry 是最便宜地证明"这棵树里的提交都还在"的方式。反过来，`pre_merge` 这类名字会诱导相反的结论。

**边界 / 反例**：
- ancestor 只覆盖已提交历史。本次 `libsuc221` 工作树与 `pre_merge` HEAD 在 `CLAUDE.md`、`README.md`、`docs/quick_start.md`、`include/track/orion_api.h` 四个文件上都是 `DIFF`，脏改动必须另做 diff/搬运，不能被"包含"结论覆盖。
- 只验一个方向不足以下"两树等价"的结论；需双向检查，且包含关系不等于内容一致（脏工作树、未跟踪文件都不在 ancestry 里）。
- 切片里这条批量 check 命令标了 `✗`（非 0 退出）但输出仍有 `YES` 行：脚本不能只靠退出码判断"全部包含"，要逐行读结果。

**证据（切片命令 ↔ 结果）**：
- `check(){ if git -C "$1" merge-base --is-ancestor "$2" "$3" ... }` → `YES feat/pcf-m6-integration is ancestor of HEAD (libsuc221)`、`YES origin/feat/pcf-m6 is ancestor of HEAD (libsuc221_pre_…)`。
- `h=$(git -C libsuc221 rev-parse HEAD)` → `libsuc221 HEAD=707eee728c46651da439b13ce8a4bdc07fb47f4a`；`git -C libsuc221_pre_merge merge-base --is-ancestor "$h" HEAD` → `pre_merge contains libsuc221 HEAD`。
- `for f in CLAUDE.md README.md docs/quick_start.md include/track/orion_api.h` 与 pre_merge HEAD 比较 → 四个文件均 `DIFF`。
- 收尾 `ls -d libsuc221* libucm221 suc221_track …` → `none (all moved)`，即 12 个散落目录最终收进一个根目录。
