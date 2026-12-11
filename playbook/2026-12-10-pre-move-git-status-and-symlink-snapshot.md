---
id: pre-move-git-status-and-symlink-snapshot
type: lesson
status: validated
scope: global
domain: verification
tags: [git, migration, baseline, git-status, symlink, multi-repo]
triggers:
  - "要把十几个仓库/子目录整体搬到新根目录"
  - "搬迁后要回答各仓的未提交改动、分支有没有丢"
  - "搬完 git status 与记忆里的改动集对不上（失败信号：没有搬迁前基线）"
  - "仓库里有指向绝对路径的软链，搬迁前想留底"
  - "多仓整合收尾要写『没丢改动』，手上只有 git log"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a2597f-4d36-7783-858f-df13ad386c86
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
related: [2026-07-27-git-mv-bulk-verify-byte-identical-renames, multi-repo-status-script-distinguish-uncloned-vs-clean]
---

# 整体搬迁多仓目录前，把每仓 git status 与全部绝对软链落盘成快照，搬后按仓并列 pre/now

**主张**：把十几个仓库/子目录整体搬进新根目录前，先在旧路径生成一份可复核快照：逐仓 `git status --porcelain` + 所有绝对软链（本次 `/tmp/suc221-premove.txt`，194 行）。搬后按仓名从快照取回 `pre`，与 `now` 并列，才有基线回答"每个仓的未提交改动、软链目标有没有变"。本次搬后命令确实按 `cfar/cfar now` / `cfar/cfar pre` 并列取数，`now` 段保留了完整的 5 项未提交状态。

**为什么**：`mv` 成功只说明文件到了新路径，不说明脏工作树和软链都还在。未提交状态与未被跟踪的软链不在 `git log` / `git diff` 的覆盖里；没有搬迁前基线，"前后一致"只能靠记忆，而记忆正好最容易骗过自己。

**边界 / 反例**：
- 快照只覆盖 git 可见状态与显式列出的软链；`.gitignore` 里的 `build/`、`data/` 等要另按目录抽查（本次 build 目录是搬家后单独 `du`/`find` 清理的）。
- 快照里是旧绝对路径，搬后不能直接按新路径 grep；要按"仓名 → 老路径"的映射读取。
- **本条不宣称本次已完成等价性证明**：切片只保留了 `cfar/cfar now` 段（` M CMakeLists.txt`、` M README.md`、`?? cmake/gocfarConfig.cmake.in`、`?? dist/`、`?? docs/superpowers/plans/…`），`pre` 段被截断，看不到两边是否逐项相等；其他仓也只有 `branch + 日期 + sha` 列表，没有逐仓 status 对账。要用这条做法下"没丢改动"的结论，必须把 pre/now 两段输出完整留档。
- 快照文件在 `/tmp`，重启即失；需要长期留证的搬迁应写进仓库外的持久目录。

**证据（切片命令 ↔ 结果）**：
- 搬迁前脚本：`cd ~/Dev && set -euo pipefail`，注释 `# 0) 记录各 git 仓状态与所有绝对软链，便于回溯`，按仓写入 `/tmp/suc221-premove.txt` → `194 /tmp/suc221-premove.txt`，紧接 `=== moved ===`。
- 搬后对账命令：`cd ~/Dev/suc221 && echo "=== cfar/cfar now ==="; git -C cfar/cfar status --porcelain; echo; echo "=== cfar/cfar pre ==="; sed -n '/^--- suc221-cfar\/c…`（从快照抽 pre）→ `now` 段：` M CMakeLists.txt`、` M README.md`、`?? cmake/gocfarConfig.cmake.in`、`?? dist/`、`?? docs/superpowers/plans/2…`。
- 搬后逐仓解析：`=== git repos === doa task/array-layout-doa-perf 2026-08-03 e3a4d36 pointcloud …`，各子仓仍能各自给出 branch/date/sha。
- 旧路径清空：`ls -d libsuc221* libucm221 suc221_track …` → `none (all moved)`；数据侧 `radar-data/suc221 links === OK`。
