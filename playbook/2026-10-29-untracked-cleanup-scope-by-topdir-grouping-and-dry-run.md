---
id: untracked-cleanup-scope-by-topdir-grouping-and-dry-run
type: playbook
status: validated
scope: global
domain: git-hygiene
tags: [git, untracked, cleanup, git-clean, dry-run, scope]
triggers:
  - "要一次性删掉工作区里上百个未跟踪文件（某次改造/实验的残留）"
  - "清理前分不清哪些未跟踪目录是本次产物、哪些是别的工作留下的"
  - "手已经放在 git clean -fdx / rm -rf 上，却还没看将被删的具体路径（失败信号）"
  - "清理完 git status 干净，但说不清删除范围是怎么圈定的"
created: 2026-10-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:5178270e-4b9b-4748-8c83-2e0f4567b2c7
last_verified: 2026-10-29
superseded_by: null
schema_version: 1
related: [cleanup-untracked-via-trash-not-rm, backup-worktree-before-git-reset-hard]
---

# 清未跟踪残留：先按顶层目录归组数规模，再 `git clean -nd` / `-ndX` 干跑，最后才删

## 主张

删除未跟踪残留前固定做两步，都不改盘：

1. **归组**：`git status --porcelain -uall | grep '^??' | sed 's/^?? //' | cut -d/ -f1-2 | sort | uniq -c`
   把几百行未跟踪项压成"每个顶层/二级目录各多少条"，用它划分归属（哪些目录是本次改造产物、哪些是既有未跟踪工作）；
2. **干跑**：`git clean -nd`（看未跟踪）与 `git clean -ndX`（看被忽略）各跑一次，逐条读出将被删除的路径。

看清范围后再执行删除，删除范围按目录清单来列，而不是按"整个工作树脏就该 `git clean -fdx`"来猜。

## 为什么

`git status --porcelain -uall` 的原始输出在几百条规模下无法眼读，`-uall` 还会把目录展开成单文件；归组把"这个目录要不要动"变成十几次判断。干跑则补上归组看不到的具体路径（尤其 `-ndX` 才能看到 `.cache/`、`build/` 这类被忽略目录），避免把与本次改造无关的未跟踪工作一起清掉——未跟踪文件没有 `git checkout` 兜底。

## 证据（session 5178270e 切片，命令 ↔ 结果）

- `$ git status --porcelain -uall | grep '^??' | sed 's/^?? //' | cut -d/ -f1-2 | sort | uniq -c`
  ↳ `124 python/viz` / `38 evidence/inventory` / `34 python/tests` / `8 evidence/screens` / `4 governance/tasks` 等 —— 规模与归属一次看清。
- `$ git clean -ndX | head -30 && echo "=== 未跟踪目录整体 ===" && git clean -nd | head -40`
  ↳ `Would remove .cache/` / `Would remove build/` / `Would remove core/.cache/` / `Would remove core/src/dpu/doa/.cache/` … —— 被忽略目录的具体路径在此才可见。
- 随后按清单定点删除而非全树清空：`rm -rf build data/ui_state.json` + `find . -type d \( -name __pycache__ -o -name .pytest_cache \) -prune -exec rm -rf …`，再用 `rmdir scripts python/viz/sim python/viz/ui/panels …` 收掉被搬空的空目录。
- 收尾：`git status --porcelain` ↳ `干净`；紧接着 `=== 重新构建 ===` ↳ `-- Configuring done (0.7s)`（删除 build/ 后重新 configure 成功）。末条结论统计：`已删除的内容（253 项 …）`。

## 边界 / 反例

- 两个干跑缺一不可：`git clean -nd` **不含**被忽略文件，`git clean -ndX` **只含**被忽略文件；只跑其中一个会漏掉一半删除面。
- 归组用 `cut -d/ -f1-2` 会把放在仓库顶层的散文件截成文件名本身，顶层散文件多时再跑一次 `-f1` 另看。
- 本条只管"删除范围怎么圈定"，不管删除手段：单个文件交互式删除用移废纸篓（见 `cleanup-untracked-via-trash-not-rm`），批量清理时 `rm -rf` 的取舍需另行判断。
- 归组出来的目录不一定都属于本次改造；切片里 `python/tests`、`governance/tasks` 这类目录要按内容/时间判断，不能只看条数。

## 失败信号（未来命中即该想起本条）

- 直接 `git clean -fdx` 或 `rm -rf` 一批目录，事后才问"被删的里面有没有别的东西"。
- 报告里说"清理了 N 项"，但 N 是从 `git status | wc -l` 得来的，没有按目录分类的清单。
