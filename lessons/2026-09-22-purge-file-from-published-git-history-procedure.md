---
id: purge-file-from-published-git-history-procedure
type: lesson
status: candidate
scope: global
domain: git-workflow
tags: [git, history-rewrite, filter-branch, force-with-lease, secrets, procedure]
triggers:
  - "要把某个文件从**已 push 的 git 历史**里彻底清掉（误入的明文/大文件/凭据）"
  - "filter-branch 跑完了，但 git log 里那个文件还在"
  - "历史重写后 force-with-lease 被拒，报 stale info"
  - "只从跟踪里 git rm 了，但没确认历史里是否还在"
created: 2026-09-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-09-22
superseded_by: null
schema_version: 1
related: [git-add-a-verify-staged-catches-gitignore-gaps, backup-untracked-file-before-edit, git-check-ignore-before-committing-sensitive-notes, cleanup-untracked-via-trash-not-rm]
---

# 从已发布历史里清除一个文件：4 个坑与完整步骤

**主张**：`git rm` 只把它移出**当前树**；要移出**历史**必须重写并强推。这条路有 4 个会让人
「以为做完了其实没做」或「做砸了」的坑，按下面顺序走可以全避开。

```bash
cd <repo>
# 0) 先把「不可逆」变成「可逆」——这是敢动手的唯一前提，且要【验证可还原】而不是只备份
git bundle create ~/<repo>-history-backup-<日期>.bundle --all
git clone --mirror . ~/<repo>-mirror-<日期>.git
git bundle verify ~/<repo>-history-backup-<日期>.bundle      # 验证
git clone -q ~/<repo>-history-backup-<日期>.bundle /tmp/chk  # 真拉一次，并在里面确认被删文件还在

# 1) 重写（工作区必须干净，否则 filter-branch 直接拒绝）
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch --force --index-filter \
  'git rm -r --cached --ignore-unmatch "<path1>" "<dir2>" >/dev/null 2>&1 || true' \
  --prune-empty -- --all

# 2) ⚠ 必须清残留，否则第 3 步的验证会骗你
rm -rf .git/refs/original
git reflog expire --expire=now --all
git gc --prune=now --aggressive

# 3) 验证（三条都该 0 命中）
git log --all --oneline -- "<path1>" | wc -l
git rev-list --objects --all | grep -E '<关键词>'
git log --oneline origin/main -- "<path1>" | wc -l     # 远端那条要 fetch 后再查

# 4) 强推：先 fetch 拿真远端 SHA，再显式 lease
git fetch origin
git push --force-with-lease=main:$(git rev-parse origin/main) origin main
```

## 四个坑（本次实测的形态）

1. **漏了第 2 步 ⇒ 以为没清掉**。`filter-branch` 会把旧 ref 留在 `refs/original/`，
   而 `--all` **算上它们** —— 实测清之前 `git rev-list --all --count` 报 **1440 = 新旧两套之和**，
   清之后才是 **780**。
2. **`--force-with-lease` 报 `stale info` 被拒**。原因不是别人动过远端，而是
   `filter-branch --all` **把 `refs/remotes/origin/*` 也一起改写了** —— 本地记的 `origin/main`
   变成改写后的 SHA、与真远端对不上。正解：先 `git fetch origin`，再用
   `--force-with-lease=main:<刚 fetch 到的 SHA>`。
3. **fetch 时若看到「远端 SHA 与我记录的不一致」，先查明那是什么再推**。本次是
   `39d8977` —— 查明它**就是我自己重写前那个提交的旧 SHA**（比对 tree 后确认只差之后新增的 2 个文件），
   无损失。**若跳过这一步，可能把别人的提交推没了。**
4. **`pip install git-filter-repo` 被 PEP 668 挡住时，不要改为下载单文件脚本运行** ——
   外部代码使用前要有验证链（本库原则）。用 git 自带的 `filter-branch` 就够（本次 781 提交 / 秒级）。

## 边界 / 反例

- 重写**改变所有后续提交的 SHA**：任何其它 clone 都会分叉。**动前先确认没有别人的工作克隆**
  （`git remote -v` + 找同名本地目录），并确认 remote 是**私有**的。
- `--prune-empty` 会删掉「只改了被清文件」的提交（本次少 1 个）。需要保留提交历史形状时去掉它。
- 判据「清干净了」是**三条验证全 0**，不是「命令跑完了」。
