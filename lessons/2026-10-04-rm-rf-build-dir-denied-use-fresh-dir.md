---
id: rm-rf-build-dir-denied-use-fresh-dir
type: lesson
status: candidate
scope: global
domain: tooling
tags: [claude-code, classifier, rm-rf, build-dir, cmake]
triggers:
  - "想用 rm -rf build/ 清掉 CMake 构建目录再重配"
  - "命令被 Claude Code auto mode classifier 拒绝，理由 [Irreversible Local Destruction]（失败信号）"
  - "需要在不清理旧目录的前提下切换 CMAKE_BUILD_TYPE 重配"
  - "无人值守会话里维护多个构建缓存（Debug/Release/交叉）"
created: 2026-10-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:9edc5135-0c41-4d5f-8a58-26d6ec7174de
last_verified: 2026-10-04
superseded_by: null
schema_version: 1
related: [claude-code-classifier-blocks-python-heredoc-file-rewrite]
---

# rm -rf 清构建目录会被 auto 分类器拒绝，改用新目录名

## 主张

在 Claude Code auto 模式里不要用 `rm -rf` 清构建目录——分类器会以 `[Irreversible Local Destruction]` 在执行前拒绝；改用新的目录名（build-rm / build-rn）另起构建，不要重试原命令。

## 为什么

拒绝发生在命令执行之前，重试同一条 rm 只浪费一轮；换个目录名零成本，还能并行保留旧构建用于对照/回退。会话里两条 rm -rf 都被拒，随后两次构建分别落在新目录并正常出结果。

## 证据（切片命令 ↔ 结果）

- `rm -rf build build-n && docker run ...` → `✗ Permission for this action was denied by the Claude Code auto mode classifier. Reason: [Irreversible Local Destruction].`
- `rm -rf build-m && (cmake ... -DCMAKE_BUILD_TYPE=Debug -DMMW_WERROR=ON ...)` → 同样被拒。
- 随后 `docker run ... -B build-rn -DCMAKE_BUILD_TYPE=RelWithDebInfo ...` 与本地 `cmake ... -B build-rm -DCMAKE_BUILD_TYPE=Debug ...` 均 `cfg=0` 正常配置/构建。

## 边界

- 这是本 harness 的分类器行为，不是文件权限问题；构建产物之外的删除（数据/源码）本来就该走人工确认，不要用换名技巧绕过。
- 若确实必须原地清目录，交给用户手动执行，或在人工审批模式下进行。
