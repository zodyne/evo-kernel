---
id: shared-scratch-glob-rm-denied
type: lesson
status: candidate
scope: global
domain: tooling
tags: [claude-code, classifier, rm, shared-scratch, pdftoppm, temp-files]
triggers:
  - "在 Claude Code auto 模式里用 rm -f /tmp/pg-*.png 清共享临时目录后重渲染"
  - "命令被分类器拒绝，理由 [Shared Scratch Sweep]（失败信号）"
  - "想删 /tmp 下自己上一轮生成的 pdftoppm 页图再重跑"
  - "需要重新生成同名临时图，纠结要不要先 rm 旧文件"
  - "pdftoppm 输出目录里已有同名 PNG，担心不删会叠加旧页"
created: 2026-11-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6df003af-5899-4fb6-ae0a-a9239915fabb
last_verified: 2026-11-04
superseded_by: null
schema_version: 1
related: [claude-auto-classifier-blocks-two-action-classes]
---

# 共享 scratch 目录的通配 rm 会被 [Shared Scratch Sweep] 拒绝：让渲染工具覆盖即可

**主张**：在 Claude Code auto 模式里不要用 `rm -f /tmp/pg-*.png` 这类共享 scratch 目录的通配删除——分类器会以 `[Shared Scratch Sweep]` 在执行前拒绝整条命令；`pdftoppm` 会覆盖同名输出，直接重跑即可，或改用带唯一前缀/独立子目录的输出路径。

**为什么**：拒绝发生在命令执行前，`&&` 后面的渲染也不会跑，重试同一条命令只浪费一轮。共享 `/tmp` 下的通配删除无法证明只删自己的文件，分类器按“共享 scratch 清扫”拦截；而 `pdftoppm` 对已存在的同名文件是覆盖写，不需要预先删除。

**证据（切片命令 ↔ 结果）**：

- `rm -f /tmp/pg-*.png && pdftoppm -png -r 90 main.pdf /tmp/pg && ls /tmp/pg-*.png` → `✗ Permission for this action was denied by the Claude Code auto mode classifier. Reason: [Shared Scratch Sweep] ...`
- 去掉 `rm` 重跑 `pdftoppm -png -r 90 main.pdf /tmp/pg && ls /tmp/pg-*.png` → `/tmp/pg-01.png ... /tmp/pg-08.png`（正常生成）。

**边界 / 反例**：

- 这是本 harness 的分类器行为，不是文件权限问题；不要用 `find /tmp -delete` 或换 shell 绕过。
- 若确实需要清理，改用唯一目录（如 `/tmp/pg-<pid>/`）并在任务结束后由人清理，或让工具覆盖。
- 本条只覆盖“共享 scratch 通配删除”这一类；`rm -rf build/` 的 `[Irreversible Local Destruction]` 是另一类。

**失败信号**：

- 看到 `[Shared Scratch Sweep]` 后原样重试 `rm -f /tmp/*.png`，或把删除藏进 `find ... -delete`。
- 因为不敢删而放弃重渲染，继续用上一轮的旧页图。
