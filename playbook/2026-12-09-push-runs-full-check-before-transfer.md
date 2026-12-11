---
id: push-runs-full-check-before-transfer
type: lesson
status: validated
scope: project:afm761
domain: git
tags: [git, pre-push, pytest, gate, timeout]
triggers:
  - "在 AFM761 仓库 git push 长时间没有输出，怀疑卡死"
  - "push 输出里出现 pytest 摘要 / check: PASS，不确定是谁跑的（失败信号：以为远端在跑测试）"
  - "给 git push 设了短超时被中断，远端到底收到没有"
  - "想跳过推送前的全量检查直接推"
  - "要判断一次 push 是否真的落到远端"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254de-5db7-772d-bfcf-af95d58ee01d
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [pre-push-hook-tested-by-fake-stdin, doc-ledger-column-is-not-enforcement]
---

# 本仓 `git push` 会先跑全量 check（约 70 s），push 输出里的 pytest 摘要是钩子打的

**主张**：`git push` 在 AFM761 仓库不是秒级网络操作——pre-push 钩子会先跑全量检查，输出里带
`509 passed, 3 xfailed, 36 subtests passed in 70.33s` 与 `check: PASS`，之后才是 `To <remote> <old>..<new> main -> main`。
给 push 留 ≥2 分钟；判断推送成功要看到 `check: PASS` **和** `old..new` 那行同时出现，只有前半段说明钩子过了但还没传。

**证据（切片命令 ↔ 结果）**

- 第一次（main + tag）：`GIT_SSH_COMMAND='ssh -o ConnectTimeout=10 -o BatchMode=yes' git push origin main fw-v1.4.0 2>&1 | tail -5` →
  `509 passed, 3 xfailed, 36 subtests passed in 70.33s (0:01:10)` / `check: PASS` / `To <gitlab-host>:tangfuqiang/afm761.git   c3…`
  —— pytest 摘要出现在 **`git push` 的输出里**，不是分开跑的测试命令。
- 第二次（同一个 remote，只推 main）：`git push origin main 2>&1 | tail -4` →
  `check: PASS` / `To <gitlab-host>:tangfuqiang/afm761.git` / `d2cf7d6..8a44ade  main -> main`。
- 推第二个 remote 时同样带这行：`git push local-gitlab main fw-v1.4.0 2>&1 | tail -5` →
  `check: PASS` / `To ssh://localhost:2222/root/afm761-dev.git` / `89608a9..78f7396  main -> main` / `* [new tag] fw-v1.4…`。
- 耗时量级可独立对照：同会话 `nohup awr2e44p-main/tools/check.sh &` 轮询，`sleep 20` / `sleep 45` / `sleep 30` 之后
  pytest 仍只到 `[ 56%]`，与前一条 `70.33s` 的全量耗时同一量级。

**为什么**：`pre-push` 在数据开始传输之前运行，钩子不通过就一个 ref 也不会推出去。所以这个仓库里 push 的墙钟时间
= 全量测试时间 + 传输时间；把 push 当纯网络操作设 30 秒超时，会在钩子跑到一半时中断，远端什么都没收到，
而本地看起来只是"push 没反应"。

**边界 / 反例**

- 钩子脚本内容（`.githooks/pre-push`）在切片里没被读到，本条是从 push 输出**推断**钩子存在与它的输出格式；
  `check: PASS` 的确切打印者（钩子 vs `release.sh`）未逐行核实。
- 切片里没有一次 `check: FAIL` 的拦截过程，因此不能断言"失败时远端一定保持不动"——这是 `pre-push` 的机制，
  不是本次观察。
- 别的仓库/别的 remote 不一定有同一钩子；`local-gitlab` 也出现 `check: PASS` 只说明本仓配置对多个 remote 生效，
  不能推广到任意仓库。

**失败信号（未来命中即该想起本条）**

- push 命令被 30/60 秒超时打断，随后 `git ls-remote` 显示远端 ref 没变。
- 看到 push 输出里的 `509 passed` 就去别处找"谁跑了测试"。
- 为了"省时间"加 `--no-verify` 跳过推送前检查，却仍指望远端门禁拦住。
