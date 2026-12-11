---
id: firmware-semantics-pin-to-tag-via-subtree-diff
type: lesson
status: validated
scope: project:afm761-dev
domain: version-control
tags: [git, tag, diff-scope, firmware-semantics, provenance, read-only-recon]
triggers:
  - "按固件源码回答『某个 release 版本（如 fw-v1.4.0）的行为』，结论要给别人当依据"
  - "报告里写『该版本固件如此』，但手上只有当前 HEAD / 工作树的源码（失败信号）"
  - "工作树里有 M 文件，犹豫读到的代码算 HEAD、算 tag 还是算本地未提交版"
  - "release tag 之后还有若干提交，要判断这些提交会不会推翻你的源码结论"
  - "想把结论锚到 tag，又不想逐个文件读 diff"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25f5a-755a-7065-b303-6a98fb18f1c9
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [release-tag-invisible-in-head-log, subdir-log-head-differs-from-repo-head, baseline-dirty-scan-must-scope-to-reviewed-paths]
---

# 源码结论要挂到 release tag 上，得同时给『工作树状态』与『tag↔HEAD 子树 diff』两条证据

**主张**：把读源码得出的固件行为结论挂到某个 release tag（如 `fw-v1.4.0`）上时，至少要给两条可复核的版本证据：① `git status --short`——说明你读的是干净树还是带 `M` 的工作树；② `git log --oneline <tag>..HEAD` + `git diff --stat <tag> HEAD -- <相关子树>`——说明 tag 与你实际读的那棵树在**该子树上**是否等价。缺任一条，「该版本就是这样」都不可复核。

**为什么**：读代码时读到的是工作树，而结论常被下游当成"某个发布版本的性质"来用。两处会静默分叉：工作树可能带着未提交改动（本例 3 个 `M` + 1 个未跟踪目录）；tag 之后还可能有新提交，但提交**标题**属于 docs/ci 并不自动证明代码子树没变——只有按子树立 diff 才能说"这 3 笔没碰这段语义"。

**证据（切片命令 ↔ 结果）**
- `$ git -C /Users/zodyne/Dev/afm761-dev status --short; … describe --tags --always; …` → ` M awr2e44p-main/docs/README.md`、` M viewer/README.md`、` M viewer/docs/README.md`、`?? 2026-12-07-153333-this-session-is-being-`（存在未提交改动，读的不是纯 tag 树）。
- 末条回答的版本锚：`以下以当前 fw-v1.4.0-3-g8a44ade 为参照` —— describe 显示 tag 之后还有 3 笔。
- `$ git -C … log --oneline fw-v1.4.0..HEAD; git -C … diff --stat fw-v1.4.0 HEAD -- awr2e44p-main/dss` → `8a44ade ci: 移除 GitLab 流水线，构建与发布改在本地`、`d2cf7d6 docs: v1.4.0 发布说明改用仓库内路径，release 副本链接不再指向不存在的目录`、`78f7396 release: v1.4.0 单帧点延…`（3 笔，标题层面全是 ci/docs/release）。
- 末条回答据此写：``fw-v1.4.0` 标签到当前提交的 MSS、CM4、C66、`include` 无差异`。

**边界 / 反例**
- 切片里 `git diff --stat … -- awr2e44p-main/dss` **没有留下任何 stat 行**（结果在提交标题后即被截断），所以"MSS/CM4/C66/include 无差异"这句出自末条回答、不是切片里的命令输出；复用这条做法前必须重跑该 diff 自己看。
- 提交标题像 docs/ci **不等于**代码子树无差异；反过来，代码子树有 diff 也不必然推翻语义结论（可能只改注释）。判据只能是子树 diff 的内容。
- `git status --short` 有 `M` 不代表被读的那个子树脏，应收窄成 `git status --short -- <子树>` 再判。

**失败信号（未来命中即该想起本条）**
- 报告只说"当前 HEAD / 当前工作树是这样"，而读者要按某个 release tag 用。
- 写了"该发布版本固件如此"，却拿不出任何 tag↔HEAD 的 diff 证据。
- 因为 `git log <tag>..HEAD` 里全是 docs/ci 提交，就直接推断代码行为未变。
