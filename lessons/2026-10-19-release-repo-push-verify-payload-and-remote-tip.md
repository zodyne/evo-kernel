---
id: release-repo-push-verify-payload-and-remote-tip
type: lesson
status: candidate
scope: global
domain: git
tags: [git, push, fast-forward, bundle, release-repo, diffstat]
triggers:
  - "从本地仓库或临时克隆往发布/镜像仓库推提交，push 成功就当内容正确"
  - "推送输出里出现 remote branch tip <sha> (expect <sha>) new tip <sha>"
  - "只想把某次提交的两三个文件带上发布线，担心顺手带上无关改动（失败信号：diffstat 多于预期文件）"
  - "发布仓库的 base 分支可能被别人更新过，准备直接 push"
  - "用 git bundle / 临时 clone 做发布通道，需要先核对包里到底有什么"
created: 2026-10-19
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ae011979-009b-4e91-ad79-3bf796ca0e35
last_verified: 2026-10-19
superseded_by: null
schema_version: 1
related: [git-bundle-for-host-without-git-server-access]
---

# 推发布仓库前先核对「包内容只含预期文件」与「远端 tip == 记录到的 base」，push 成功不等于推对了东西

**主张**
用 bundle / 临时克隆往发布仓库送提交时，要把两件事显式核对一遍再 push、push 完再核对一次：(1) 这次要推的内容清单只含预期文件（本例恰好两个：`.gitlab-ci.yml` 与 `ci/import_tracker.py`）；(2) 远端分支 tip 等于先前记录到的 base，push 后打印新 tip。`git push` 返回 0 只说明传输成功，不说明推上去的是你以为的那一份、也没证明是快进。

**为什么**
发布仓库是另一条历史线（本会话里本地仓库与 `relrepo` 是两条线，靠临时克隆 + push 对齐），本地工作区通常还带着一堆与发布无关的改动。只要一次 `git add -A` 或一次错误的 base，无关改动就会静默进入发布线；而这类污染在 push 输出里完全看不出来，只有在事后 diff 里才暴露。tip 断言把"我以为远端在哪"变成可比对的字面量。

**证据（本会话命令 ↔ 结果，切片）**
- 推送内容清单被显式打印且与预期一致：`↳ bundle 32ef42e split 17ed95ca33141ed32911c5c0fbbf5c246f2dab05  .gitlab-ci.yml | 2 +-  ci/import_tracker.py | 8 +++`（同一结果在本会话出现两次：一次是提交改为"跟踪版本下拉加入 v1.0.12-beta"，一次是发布通道复跑）。
- 推送前断言 + 推送后回显 tip：`↳ remote branch tip 1033b0d1e6b63026f5d6e837309896ff47003002 (expect 1033b0d1e6b63026f5d6e837309896ff47003002) new tip dd1...`——`expect` 与 `tip` 相同才算 base 没漂。
- 推送通道带显式的代理绕过与工作目录：`cd "$SP/relrepo" && unset HTTP_PROXY HTTPS...`（内网 GitLab，见同会话多次 `unset HTTP_PROXY HTTPS_PROXY`）。
- 推送成功后才有 MR：`↳ MR !13 http://<lan-ip>:55211/xuxiaoce/ucm221/-/merge_requests/13`；同一链路的合并提交为 `merge commit 1033b0d1...  .gitlab-ci.yml | 26 ++++++----  ci/apply_var...`。

**边界 / 反例**
- 若发布流程本来就要求"整条分支一起推"，包内容清单只该核对分支范围，不该按文件数卡；本条反对的是"没核对就推"，不是"必须只推两个文件"。
- 远端 tip 断言在多人同时推同一分支时会误报（别人先推了），此时应 `fetch` 后重算 base，而不是 `--force`。
- 强制推送（`--force-with-lease`）场景下 tip 断言尤其关键：`--force-with-lease` 依赖的正是"你以为的远端值"。详见 `git-bundle-for-host-without-git-server-access`（bundle 作为传输通道的那一面，本条管的是推送前后的内容与 tip 核对）。
