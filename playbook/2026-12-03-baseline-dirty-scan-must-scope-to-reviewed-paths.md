---
id: baseline-dirty-scan-must-scope-to-reviewed-paths
type: lesson
status: validated
scope: global
domain: version-control
tags: [baseline, dirty-worktree, git-status, read-only-review, provenance]
triggers:
  - "只读评审/审计一个还没提交的活工作树，报告开头要写『基线：<sha> @ <时间>』"
  - "仓库整体 `git status --short` 里有若干 M，想据此判断被审的那几个文件是否等于 HEAD（失败信号：把『仓库脏』等同于『被审路径脏』）"
  - "评审结论要锚到 file:line，却说不清该行号对应的是 HEAD 版本还是工作树未提交版本"
  - "评审与实施并行：别的目录正在被改，被审子树其实是干净的"
  - "收窄跑 `git status --short -- <被审路径>` 输出为空，就想直接当作『这些文件 == HEAD sha』（边界：路径可能未被跟踪/被 ignore）"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a237a9-4d5b-7040-bfb4-b82a3cd8e899
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [stamp-baseline-before-review, dirty-worktree-port-baseline-must-pin-uncommitted-state, subdir-log-head-differs-from-repo-head, nested-repo-ignored-outer-git-status-clean]
---
# 基线戳里的 HEAD sha 只覆盖被审路径：脏状态取证必须收窄到 `git status --short -- <被审路径>`

## 主张

写「基线：`<sha>` @ `<时间>`」时，那个 sha 是可引用范围取决于**被审路径**是否等于 HEAD，而不是仓库是否脏。所以要分开取两次证：① 仓库级 `git status --short`（回答「这个 checkout 是不是活工作树」）；② 收窄的 `git status --short -- <被审路径…>`（回答「我读的那几个文件是否等于 HEAD」）。只有 ② 为空，才能把 `file:line` 结论直接锚到 HEAD sha；② 非空则报告要写明「被审路径含未提交改动」，sha 只标 checkout 版本。

## 为什么

两个问题答案可以相反，而且不会被任何命令主动提示。本会话：仓库级 status 有 4 处 `M`（含 `python/`），但把范围收到实际读的 `python/viz/ui`、`python/viz/diagnostics`、`python/viz/pipeline.py`、`python/bin` 后输出为空——即「仓库在动，但我审的这部分就是 HEAD」。反过来同样成立：别人正在改你审的目录时，仓库级 status 看起来「只是有点脏」，而你的 `file:line` 已经过期。只有仓库级那一条就写基线，等于用错误的粒度背书结论；只有收窄那一条，则漏掉「同一工作树还有并行改动」这个交接信息。

## 证据（本会话切片，命令 ↔ 结果）

- `$ git -C /Users/zodyne/Dev/algommw status --short; git -C /Users/zodyne/Dev/algommw log -1 --format='%h %cI %s'`
  ↳ ` M docs/adr/0022-align-with-firmware-r10.md  M docs/archive/README.md  M profiles/afmccmdualslow/profile.toml  M python/`（切片在此截断，`log -1` 那半条的结果没出现在切片里）——仓库级：脏。
- `$ date '+%Y-%m-%dT%H:%M:%S%z'; git -C /Users/zodyne/Dev/algommw status --short -- python/viz/ui python/viz/diagnostics python/viz/pipeline.py python/bin`
  ↳ `2026-12-03T00:51:10+0800`，收窄后的 status **无输出**（空 = 被审四路径相对 HEAD 无改动）。
- 末条 assistant：「只读审查：`/Users/zodyne/Dev/algommw`，基线 `536b33d`，2026-12-03 00:51 +0800。未修改文件、未运行 GUI 或测试。入口：`python/viz/ui/window.py:360` → `ui/screens/decouple.py:79` → `ui/views/decouple.py:843`…」——基线、时间、入口三者齐备，且与收窄 status 的空输出自洽。

## 边界 / 反例

- 收窄 status 为空的含义只是「这些路径相对 HEAD 无未提交改动」；若路径未被跟踪、被 `.gitignore` 忽略或是嵌套仓库，同样会静默为空（见 `nested-repo-ignored-outer-git-status-clean`），必要时先 `git ls-files -- <path>` 确认在版本控制内。
- 本条不替代 `stamp-baseline-before-review`（要有 sha + 时间戳）与 `dirty-worktree-port-baseline-must-pin-uncommitted-state`（跨仓逐字搬入要钉未提交状态 + 逐文件 sha256）：本条只管「评审基线的脏状态取证粒度」。
- 只写收窄那条也不够：只报「被审路径干净」会漏掉「同一工作树别处有并行改动」，交接时对方会以为整个 checkout 等于 HEAD。
- 本会话未出现「被审路径确实脏」的分支，该分支的处置（报告注明 → 结论需按未提交版本复核）是按对称性推出，未在切片里实测。
