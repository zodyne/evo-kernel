---
id: pre-push-hook-tested-by-fake-stdin
type: lesson
status: candidate
scope: global
domain: git
tags: [git, hooks, pre-push, testing, refspec, zero-oid]
triggers:
  - "写/改 .githooks/pre-push 这类推送钩子的放行与拦截规则，想验证分支、标签是否被正确拒绝"
  - "不想为了测钩子真的 push 到发布仓库（怕留下 release 分支或 v* 标签）"
  - "钩子直接 `git push` 试出来的拒绝信息与预期不一致，要能单独、反复地跑判定逻辑（失败信号：验证只能靠真推）"
  - "pre-push 钩子在中文提示语处报 unbound variable / 语法错，改完要回归放行与拦截两种路径"
  - "要给钩子加一条新规则（只收 release/* 和 v* 标签），需要可断言的通过/拒绝用例"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ef7907c6-b843-4dc9-a9b5-471500e3382b
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [release-repo-push-verify-payload-and-remote-tip]
---

# 用伪造 stdin 直接跑 pre-push 钩子来测放行/拦截，不必真推

**主张**
pre-push 是一个「从 stdin 读推送行、按规则 exit 非 0」的普通脚本，因此可以脱开 `git push` 单独测：先 `sh -n` 过语法，再把伪造的推送行管道喂给它（`<local ref> <local sha> <remote ref> <remote sha>`，新建 ref 的 remote sha 用 40 个 0），断言退出码与 stderr。本会话用这种方式得到的拒绝消息，与随后真实 `git push` 的拒绝消息逐字相同。

**为什么**
钩子的失败模式很尴尬：真推才能触发，但真推到发布仓库意味着可能已经写出 `release/*` 分支或 `v*` 标签（本次仓库里就留过 `vTEST` 和 `release/main` 需要事后 `git tag -d` / `git branch -D` 清掉）。伪造 stdin 让「规则对不对」与「推送副作用」解耦：一次可以跑完「放行用例 + 拒绝用例」，而且不进网络、不依赖远程可达。

**证据（切片命令 ↔ 结果）**
- 语法门先过：`sh -n .githooks/pre-push libsuc221/ci/snapshot_release.sh && echo "syntax ok"` → `syntax ok`。
- 伪造 stdin 跑钩子（`zero=0000000000000000000000000000000000000000` 当新建 ref 的远端 sha）：
  `snapshot_allowed=0 拒绝推送 refs/heads/main：release 远程只接收 release/* 分支和 v* 标签。 dev_branch_blocked=1 拒绝推送 refs/tags/vTEST：标签指…`
- 真实推送得到同一条判定：`out=$(git push release main 2>&1); rc=$?` → `拒绝推送 refs/heads/main：release 远程只接收 release/* 分支和 v* 标签。 error: failed to push some refs to 'http://<lan-ip>:55211/…'`。
- 同一套做法在钩子改完之后继续用来回归：改钩子（`[main e0feb96] 修正 pre-push 钩子：中文全角冒号前用花括号界定变量`）后仍能一次性看到「允许/拒绝」两组结果，不需要再推一次。

**边界 / 反例**
- 伪造 stdin 覆盖的是**规则判定**，不覆盖 git 触发钩子的时机、参数（remote 名与 URL）、以及 stdin 之外的环境（PATH、钩子可执行位、`core.hooksPath`）。这些仍要靠一次真实 `git push` 或 `git push --dry-run` 验。
- 钩子若在规则之外还读 `git` 状态（比较本地/远端实际 ref），伪造行里的 sha 必须与仓库里真实存在的提交对得上，否则测的是另一条分支（本次用 40 个 0 只针对「远端还没有这个 ref」的新建场景）。
- 本次没有把「拒绝」和「放行」都跑到全绿（输出里 `snapshot_*_allowed=0` 与预期不符的那一次，说明伪造行的 ref 写成了 `refs/heads/main` 而不是快照分支），所以这组用例的命名/断言口径仍需人看一眼，别直接当回归套件用。

**失败信号（未来命中即该想起本条）**
- 想验证钩子只能「推推看」，而每次推都在远程留下垃圾分支/标签。
- 钩子改一行就要跑一次完整 push 流程，且失败时看不出是规则错还是网络/权限错。
- 拒绝信息里出现 `refs/heads/…` / `refs/tags/…` 而你在测的分支名对不上——伪造行写错了。
