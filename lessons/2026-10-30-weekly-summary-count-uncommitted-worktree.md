---
id: weekly-summary-count-uncommitted-worktree
type: lesson
status: candidate
scope: global
domain: git
tags: [周报, 工作树, mtime, git-status, 未提交]
triggers:
  - "统计『本周/本期做了什么』时只跑了 git log --since 或只看 last_commit"
  - "某仓库 last_commit 停在几周前，但本周文件一直在改（失败信号：周报里写成『本周无进展』）"
  - "多仓周报收尾，还有仓库『零提交』，不确定是真没动还是改了没提交"
  - "要把未提交的工作量并进进展统计，又不想让 dirty 计数把日志/临时产物算成产出"
created: 2026-10-30
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd2ff608-0219-4d47-b14f-caedd8e03118
last_verified: 2026-10-30
superseded_by: null
schema_version: 1
related: [multi-repo-status-script-distinguish-uncloned-vs-clean, git-diff-empty-for-untracked-file]
---

# 判仓库本周是否活跃：git log 之外必须叠加工作树 mtime / dirty

## 主张

在本地多仓工作区里统计「本周做了什么」，只按 `git log --since=<周一>` 或 `last_commit` 过滤会把**改了但没提交**的整块工作判成「本周无进展」。必须再跑一遍工作树信号（`find -newermt <周一>` 文件清单，或 `git status --porcelain | wc -l`），两者交叉后才下结论。

## 证据（session dd2ff608 切片，命令 ↔ 结果）

- 同一会话里对一批仓库打印 `last_commit=$(git log -1 ...) dirty=$(git status --porcelain | wc -l)`：
  ↳ `evo-kernel  last_commit=2026-09-22 16:28 curate: 处理新到的一条 capture ...  dirty=495`
  随后 `find evo-kernel -type f -newermt "2026-10-26 00:00" -not -path "./.git/*" -not -path "./ops/log/*"`
  ↳ `files_modified_since_mon=47`
  —— 最后提交在 5 周前，但本周实际改了 47 个文件；只看提交会写成「本周无进展」。
- `$ cd ~/Dev/hermes-custom-ui && git log -3 --date=format:'%Y-%m-%d %H:%M' ...`
  ↳ 最新提交 `2026-08-17 18:07 421345f v2.14 收尾:patch 瘦身 ...`
  而同一轮 `find "$d" -maxdepth 2 -type f -newermt "2026-10-26 00:00"` 列出了 `hermes-custom-ui/README.md`、`display-config.yaml`、`UPGRADE.md` 等
  —— 整个仓库本周零提交，但确有本周改动的文件。
- SPC865 的专项目录：`for d in dnn-doa learned-correction closed-form; do ... first_commit=$(git log --diff-filter=A ...)`
  ↳ `dnn-doa  first_commit=  本周改动=2` / `learned-correction  first_commit=  本周改动=4` / `closed-form  first_commit=`
  —— 这些目录从未出现在「新增文件」提交里（first_commit 为空），本周改动完全不在提交历史中。

## 为什么

提交历史只记录「入库的产出」。本地研究树里，越是在探索/收尾阶段，越可能长时间不提交：本周的字节都在工作树里。反过来，dirty 计数也不能直接当工作量：evo-kernel 的 `dirty=495` 绝大多数是 `inbox/`、`ops/log/` 下的知识库记录，不是代码产出。所以正确顺序是「提交数 → 工作树文件清单（带路径过滤）→ 落到具体文件名/diff」，而不是从提交数为 0 直接推「没干活」。

## 边界

- mtime 会被 `git checkout`、构建、批量脚本刷新，不等于人工编辑；它只配当「候选活跃」信号，结论前要看到具体文件名或 `git diff --stat`。
- `git status --porcelain` 把 untracked 的生成物也算进去，统计产出时按顶层目录分组/排除（如 `-not -path "./ops/log/*"`）。
- 仓库如果本就没有提交权限或刻意不在 git 里管理（纯数据/论文目录），提交数为 0 是常态，不构成「本周无进展」的证据。
