---
id: git-diff-exclude-docs-pathspec-for-code-recon
type: lesson
status: validated
scope: global
domain: git
tags: [git, pathspec, exclude, diff, code-recon, docs]
triggers:
  - "只读定位代码改动，任务明说不用读 Markdown / 文档由另一个 agent 负责"
  - "git diff --stat 里文档行数压过代码改动，看不清真实代码改动面"
  - "要给上层报『代码改了多少行』，而 README/docs 的改动混在同一份 stat 里"
  - "想用 pathspec 把某一类文件排除出 git diff，不确定 * 与 ** 要不要都写"
  - "报告写『这个目录没动文档』，手上却只有一条带 exclude 的 diff 输出（失败信号）"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23794-dd0a-7040-bfb4-b8242c6c8f4a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [uncommitted-change-layers-staged-vs-worktree, diff-scope-subdir-filter-hides-sibling-changes, wide-rg-sweep-exclude-data-binaries, git-pathspec-literal-magic-unsupported]
---

# 只读定位代码改动时用 `:(exclude)` pathspec 把 .md 踢出 git diff --stat

## 主张

当任务明确「只看代码、不用读 Markdown」时，给 `git diff [--cached] --stat -- <path>` 追加 `':(exclude)<path>/*.md' ':(exclude)<path>/**/*.md'`，已改的 README / 文档就不会混进 stat 行数，代码改动面才一眼可读。但 exclude 后的输出**不能**用来断言「文档没改」——它只是过滤器，被排除的文件照样在 `git status` 里。

## 为什么

stat 的行数是按文件列的，文档改动没有任何标记区分——`README.md | 120 +-` 和 `cli.py | 69 +-` 并排时，读者无法把「代码改动面」从「文档改动面」里剥出来。任务已把文档划出范围（本会话派发词：`no need to inspect Markdown docs; main agent reads those`），把范围写进命令就是让过滤条件与被交付口径一致，而不是靠报告里一句「文档我没看」去区分。

## 证据（切片命令 ↔ 结果）

- 全量改动清单里**确实**有文档：`$ git --no-optional-locks status --short --branch --untracked-files=all -- viewer/` ↳ `MM viewer/README.md`（两列都 M，staged 与工作树各改了一次）。
- 但两条带 exclude 的 diff 输出里**没有任何 .md 行**：
  - `$ git --no-optional-locks diff --cached --stat -- viewer/ ':(exclude)viewer/*.md' ':(exclude)viewer/**/*.md'` ↳ `viewer/.gitignore | 1 +`、`viewer/build_windows_exe.ps1 | 2`
  - `$ git --no-optional-locks diff --stat -- viewer/ ':(exclude)viewer/*.md' ':(exclude)viewer/**/*.md'` ↳ `viewer/build_windows_exe.ps1 | 63 +-`、`viewer/mmwave_viewer/cli.py | 69 +++` …
  即 README.md 被改是事实，却完全不出现在这两份 stat 里 —— 过滤生效，且验证了「过滤后的输出不能反推文档状态」。
- 采用形式是**两条 exclude 同时给**（`viewer/*.md` 与 `viewer/**/*.md`），位置与 include 路径同在 `--` 之后。

## 边界 / 反例

- 本切片只能证明 `viewer/README.md`（一层深）被正确排除；`**/*.md` 是否必需**未做反向对照**（切片里没有「只写 `*` 时更深层 .md 漏进来」的失败实例），故不作断言，只是照抄当时生效的那组 pathspec。
- 必须保留不带 exclude 的 `git status` 作为全量清单：exclude 只作用于该条 diff，报告里写「文档未改动」是假结论（本例 README.md 就是 `MM`）。
- 与 `diff-scope-subdir-filter-hides-sibling-changes` 相反方向：那条警告「按路径/目录缩小作用域会静默漏改动」，本条是按**任务给定的范围**排除文档，前提是范围由任务明确给出且另有全量清单兜底；若范围是自己随手挑的，就落入那条的坑。
