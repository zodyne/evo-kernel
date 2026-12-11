---
id: uncommitted-change-layers-staged-vs-worktree
type: lesson
status: validated
scope: global
domain: git
tags: [git, staged, worktree, diff, code-recon, layers]
triggers:
  - "只读定位某个子目录『当前改了什么』，准备跑一条 git diff --stat 就出结论"
  - "git status --short 里出现 MM / R  这种双列状态码，要判改动落在暂存区还是工作树"
  - "git diff --cached --stat 与 git diff --stat 列出的文件集不一致（失败信号：报告只描述了一层）"
  - "git log -- <path> 只有一两条提交，工作区却看起来改了很多文件"
  - "交接/定位报告写『改动只有这些』，却说不清哪些已 staged、哪些还在工作树"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23794-dd0a-7040-bfb4-b8242c6c8f4a
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [git-diff-empty-for-untracked-file, weekly-summary-count-uncommitted-worktree, stamp-baseline-before-review]
---

# 报未提交改动必须分「暂存区」与「工作树」两层取证，两条 diff 命令的文件集可以完全不重叠

## 主张

回答「这个目录现在有哪些未提交改动」时，`git diff --cached --stat`（HEAD↔index）与 `git diff --stat`（index↔工作树）是两份**互补**的证据，缺任一条就漏掉一整层；`git status --short` 的 XY 两列是判层依据：`M ` = 仅暂存、`MM` = 两层都有、`R ` = 暂存区重命名。`git log -- <path>` 只覆盖已提交历史，解释不了当前未提交的改动量。

## 为什么

`git diff` 默认比较 index 与工作树，已 `git add` 的内容从此不在它视野里；`git diff --cached` 只比 HEAD 与 index，看不到之后再改的部分。两条都「正确」但各缺一半，且不会报任何错——重命名（`R `）尤其只在暂存区出现。本会话若只跑 `git diff --stat`，就会把「Python 包拆分与入口迁移」这一整层当成不存在。

## 证据（切片命令 ↔ 结果）

- `$ git --no-optional-locks status --short --branch --untracked-files=all -- viewer/`
  ↳ `## sync/algommw-20261126` / `M  viewer/.gitignore` / `MM viewer/README.md` / `MM viewer/build_windows_exe.ps1` / `R  viewer/OPTIMIZATION…` —— 两列同时出现 `M `、`MM`、`R`，即同一目录里三层状态并存。
- `$ git --no-optional-locks diff --cached --stat -- viewer/ ':(exclude)viewer/*.md' ':(exclude)viewer/**/*.md'`
  ↳ `viewer/.gitignore | 1 +`、`viewer/build_windows_exe.ps1 | 2`（暂存层只有这两个文件的小改动）
- `$ git --no-optional-locks diff --stat -- viewer/ …`
  ↳ `viewer/build_windows_exe.ps1 | 63 +-`、`viewer/mmwave_viewer/cli.py | 69 +++` …（工作树层是另一批、且行数远大于暂存层）
- `$ git --no-optional-locks diff --cached --name-status -- viewer/ …`
  ↳ `M .gitignore` / `M build_windows_exe.ps1` / `M mmwave_pointcloud_viewer.py` / `A mmwave_viewer/__init__…` —— 入口迁移与包拆分只存在于暂存层。
- `$ git --no-optional-locks log -10 --oneline -- viewer/`
  ↳ 只有 2 条提交（`f404652`、`761f968`）—— 提交历史无法解释当前 60+ 行的改动，必须落到未提交层。
- 末条 assistant（交付结论）↳ 「`viewer/` 当前有**两层**未提交工作：暂存区是 Python 包拆分与入口迁移；工作树在此基础上加入雷达／视频同步录制、统一回放、状态诊断和 Windows 打包。」—— 分两层报的口径与上面三条命令的文件集一致。

## 边界 / 反例

- 只跑 `git status --short` 也能看出层（双列 + `R`），但拿不到行数；只跑任一条 `--stat` 则必漏一层。两种信息都需要时三条一起跑。
- untracked 文件不出现在这两条 diff 的任何一条里（见 `git-diff-empty-for-untracked-file`），要靠 `--untracked-files=all` 或 `git ls-files --error-unmatch` 补。
- 本切片只取了 `--stat` / `--name-status`，没有读 diff 正文，因此「每层各自改了什么函数」未验证；报告内容层应止于文件名 + 行数，别替 diff 正文下结论。
- 与 `weekly-summary-count-uncommitted-worktree` 互补：那条管「本周是否活跃」（提交 vs 工作树），本条管「未提交的那部分内部还能再分两层」。
