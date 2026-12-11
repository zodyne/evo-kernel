---
id: release-tag-tree-lacks-version-bump
type: lesson
status: validated
scope: project:afm761
domain: release
tags: [git, release-tag, version-bump, reproducible-artifact, afm761]
triggers:
  - "要从 fw-vX.Y.Z tag 重建 AFM761 交付包，或核对交付包是哪个提交编的"
  - "tag 树里的 VERSION 与交付包文件名里的版本号对不上（失败信号）"
  - "发版后跑 git tag --points-at HEAD 得到空，怀疑 tag 没打上"
  - "决定 VERSION bump 该放在打 tag 之前还是之后"
  - "审计发版，手上只有 tag 名，要找出对应的源码提交"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254de-5db7-772d-bfcf-af95d58ee01d
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [release-tag-invisible-in-head-log, archive-baseline-from-head-not-worktree, dirty-worktree-port-baseline-must-pin-uncommitted-state]
---

# `fw-vX` 的 tag 树里 VERSION 还是上一版：交付包不能从 tag 复现

**主张**：本仓的 `fw-vX.Y.Z` tag 打在 **VERSION bump 之前**的源码提交上，版本号 bump、发布说明、`release/vX/`
产物都在 tag 之后的发版提交里。于是「checkout tag → 构建」得到的是**上一版版本号**的产物，无法复现本次交付包。
复现基线要写发版提交（或产物 sha256），不能只写 tag；验收发布时也别用 `git tag --points-at HEAD` 判空。

**证据（切片命令 ↔ 结果）**

- tag 指向哪：`git rev-parse fw-v1.4.0^{}` → `c35fbb9b1096e18a6a4664b71b5765e8d5526f4a`；
  同一时刻 `git log --oneline fw-v1.3.0..HEAD | cat` 顶行也是 `c35fbb9 …`，即当时 HEAD。
- tag 树里的版本号：在 HEAD=c35fbb9 时 `cat VERSION` →
  `AFM761_FW_VERSION=1.3.0` / `AFM761_FW_NAME=CCM-PAIR-QPC1-80MS-912K6` / `AFM761_FW_DATE=2026-11-18`。
- 1.4.0 只存在于发版提交：`[main 78f7396] release: v1.4.0 单帧点延迟复查 + 512 点上限 + TLV22–25` →
  `8 files changed, 214 insertions(+), 13 deletions(-)`，diff 覆盖 `VERSION`、两个 `README.md`、
  `docs/RELEASE-v1.4.0.md` 与 `release/v1.4.0/`（`git diff README.md awr2e44p-main/README.md VERSION` 显示 VERSION 被改）。
- 交付包是从工作树编的、不是从 tag：构建命令 `nohup tools/build-docker.sh --profile afmccmdual` 的首行
  `==> afm761-fw-v1.4.0-sdk040702-afmccmdual`，产物落在 `out/afm761-fw-v1.4.0-sdk040702-afmccmdual/`，
  appimage 的 sha256 = `87810335912386cf7b9a26396ee97fcdaf292477f1d166f27a9cce733ad8e352`（与
  `release/v1.4.0/SHA256SUMS`、`hardware-handoff-p27/SHA256SUMS` 里那条一致）。构建发生在 78f7396 提交之前，
  也就是说 `v1.4.0` 这个版本号当时只写在未提交的工作树里。
- 发版完成后 HEAD 已走远：`git log --oneline -3` → `8a44ade` / `d2cf7d6` / `78f7396`，而 tag 仍在 c35fbb9；
  `git ls-remote origin refs/heads/main refs/tags/fw-v1.4.0` → `8a44ade… refs/heads/main`、`28a5def… refs/tags/fw-v1.4.0`。

**为什么**：`VERSION` 是构建脚本产物命名的输入（产物名 `afm761-fw-v1.4.0-…` 直接来自它）。tag 与 VERSION bump
分成两笔提交后，「tag = 可复现基线」这个直觉就不成立：按 tag 构建会得到 `afm761-fw-v1.3.0-…` 的包，与发布说明、
`SHA256SUMS`、上板验收用的镜像都不是同一份字节。反过来，如果只记 tag 名，审计方也复现不出交付包。

**边界 / 反例**

- 切片没有给出「tag 为何打在 bump 之前」的依据（没有 `git diff fw-v1.4.0 78f7396 --stat` 的完整输出，也没有
  release.sh 的 tag 创建段），所以本条**不断言这是设计还是遗漏**，只断言两条提交树的内容差异。
- 别据此 force-move 已发布的 tag：本仓 tag 已推到两个 remote（`origin` 与 `local-gitlab`），移动它会让已发出的
  `SHA256SUMS` / 上板验收记录失去对应物。
- 若要让「tag 树可复现交付包」，正确方向是把 VERSION bump 放进 tag 之前的那笔提交，并在发布说明里写清构造提交
  ——这需要人决定，不在蒸馏环节改仓库。

**失败信号（未来命中即该想起本条）**

- 从 tag 构建出来的包名带上一版版本号（`v1.3.0` 而不是 `v1.4.0`）。
- 发版提交上 `git tag --points-at HEAD` 为空，就准备重打/移动 tag。
- 发布说明只写了 tag，没写发版提交 sha 或产物 sha256，复核方复现不出同一份字节。
