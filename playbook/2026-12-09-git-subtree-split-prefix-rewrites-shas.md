---
id: git-subtree-split-prefix-rewrites-shas
type: lesson
status: validated
scope: global
domain: git
tags: [git, subtree, subtree-split, monorepo, repo-split, sha, 验收]
triggers:
  - "把 monorepo 里的一个子目录拆成独立仓库，还想保留该目录的历史"
  - "git subtree split 跑完拿到一个新分支，想核对这条分支的提交和原仓是不是同一批"
  - "拆出的独立仓远端 HEAD 的 SHA 在原仓 git log 里查不到（失败信号：据此判定推送丢了历史）"
  - "准备拿 git log --oneline -- <子目录> 的 SHA 去比对远端仓库的提交"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254e9-9e1b-777a-ae7d-87302ec63891
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [git-subtree-add-verify-tree-hash]
---

# `git subtree split --prefix=<子目录>` 产出的是重写过的历史：提交 SHA 与原仓必然不同

## 主张

要把 monorepo 的一个子目录拆成独立仓库并保留历史，用 `git subtree split` 生成一个分支，再把
**这条分裂分支**推成新仓的默认分支。该分支上的提交是被重写过的（树重新挂在子目录内容上），
所以同一条提交的 SHA 与原仓不同——**不能**拿原仓 `git log -- <子目录>` 的 SHA 去核对远端
HEAD，否则会把「历史被重写」误判成「推错了/历史丢了」。比对要靠**提交说明 + 提交顺序**
（必要时比对 `rev-parse <分支>:<路径>` 的树哈希），不是靠 SHA。

## 为什么

`git subtree split` 不是把原提交原样搬走，而是逐个重放原分支的提交、只摘出影响该前缀的部分，
重新 create 一棵「以子目录为根」的树再提交；树的根变了 → tree 对象变了 → commit 对象必然变 →
SHA 必然变。副作用还有两个容易误读的地方：(a) 进度条按**原分支的提交总数**计数（本次 150），
不等于分裂分支的提交数；(b) 原仓里只有少数提交真正碰过该子目录，分裂分支看起来会「短很多」，
这不是丢历史。

## 证据（切片命令 ↔ 结果，切片对长命令有截断）

原仓侧，子目录历史只有 7 条，tip 是 `ca13905`：

```
$ cd /Users/zodyne/Dev/afm761-dev && git log --oneline -- viewer | wc -l && git log --oneline -3 -- viewer && …
  ↳        7 ca13905 feat: Viewer 局部世界坐标、回放播放条、兼容独立版调试 TLV 与自适应速度色阶 95407eb fix: 扩大 Viewer 的 Windows 串口接收缓冲 80daf19 feat: 保存
```

跑分裂，进度按原分支提交总数计（150）：

```
$ cd /Users/zodyne/Dev/afm761-dev && git subtree --help >/dev/null 2>&1 && echo "subtree ok" ; git branch --list viewer-standalone; echo "--- running sp
  ↳ --- running split --- 1/     150 (0) [0]2/     150 (1) [0]3/     150 (2) [0]4/     150 (3) [0]5/     150 (4) [0]6/ …
```

分裂出来的分支 `viewer-standalone`，同样三条提交说明、SHA 全变（`ca13905→38978ba`、
`95407eb→b366242`、`80daf19→8f64d9a`）：

```
$ cd /Users/zodyne/Dev/afm761-dev && git log --oneline viewer-standalone | head -10 && echo "--- count ---" && git rev-list --count viewer-standalone &&…
  ↳ 38978ba feat: Viewer 局部世界坐标、回放播放条、兼容独立版调试 TLV 与自适应速度色阶 b366242 fix: 扩大 Viewer 的 Windows 串口接收缓冲 8f64d9a feat: 保存雷达原始 .bin
```

推送后远端 HEAD 正是分裂分支的 tip `38978ba`（不是原仓的 `ca13905`），说明推上去的就是重写后的历史：

```
$ cd /Users/zodyne/Dev/afm761-dev && echo "=== remote refs ===" && GIT_SSH_COMMAND='ssh -o BatchMode=yes' git ls-remote --symref git@…
  ↳ === remote refs === ref: refs/heads/main	HEAD 38978ba9f11a81f5e7469809413bf9e87344390c	HEAD 38978ba9f11a81f5e7469809413b
```

## 边界 / 反例

- 本条只主张「分裂分支 SHA ≠ 原仓 SHA，别用 SHA 当验收基准」；`subtree split` 的参数形式
  （`--prefix=` 的具体写法、是否 `--onto`）在切片里被截断，未逐字记录。
- 分裂分支的提交条数在切片里被截断（`git rev-list --count` 的结果没显示），因此本条不给出
  「N 条原提交 → M 条分裂提交」的换算关系。
- 若子目录历史上曾被 `git subtree add` 合并进来、或存在跨目录重命名，重写后的历史可能比预期更短/更长；
  需要「内容没变」的硬证据时走树哈希比对（见 `git-subtree-add-verify-tree-hash` 的反向用法）。
- 分裂分支是本地临时物，别把它当成「原仓的镜像分支」长期双写；后续改动应在独立仓进行。

## 失败信号（未来命中即该想起本条）

- 拆仓后 `git log` 里远端 HEAD 的 SHA 在原仓搜不到，于是断定推送失败或历史丢失。
- 用 `git rev-list --count` 比「原仓提交数 vs 新仓提交数」得出「少了 N 条」的结论。
- 分裂进度条停在 `x/150` 就以为要产出 150 条提交。
