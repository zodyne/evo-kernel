---
id: release-notes-copy-needs-plain-paths
type: lesson
status: validated
scope: global
domain: documentation
tags: [release-notes, markdown, relative-links, dual-copy, release-dir]
triggers:
  - "写/改 docs/RELEASE-vX.md，同时要往 release/vX/ 放一份副本"
  - "发布说明里的相对链接在 release 副本里点不开（失败信号：../ 指到不存在的目录）"
  - "只改了一份发布说明，另一份还是旧文案（失败信号）"
  - "要给一份会被复制到别的目录深度的说明文档选链接写法"
  - "收尾要证明两份发布说明内容一致"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254de-5db7-772d-bfcf-af95d58ee01d
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [doc-relocation-link-anchor-gate, retire-doc-scan-residual-refs, extraction-brief-provenance-baseline]
---

# 发布说明有两份副本：别写相对链接，且必须同一脚本改两处

**主张**：发布说明在 `docs/RELEASE-vX.md` 和 `release/vX/RELEASE-vX.md` 各存一份。副本比原件深一层目录，
`../awr2e44p-main/docs/xxx.md` 这类相对链接在副本里会解析成 `release/awr2e44p-main/docs/xxx.md`（不存在）。
所以发布说明里写**仓库内纯文本路径**而不是 markdown 相对链接；两份副本用同一个脚本一起改。

**证据（切片命令 ↔ 结果）**

- 副本是 `cp` 出来的：`mkdir -p release/v1.4.0 && cp docs/RELEASE-v1.4.0.md release/v1.4.0/RELEASE-v1.4.0.md && cp awr2e44p-main/out/afm76…`
  → `release/v1.4.0/` 下同时有发布说明、VERSION、appimage。
- 断链的具体形态（替换脚本的 old 串，逐字取自切片）：
  `old = "按 [`雷达数据输出协议.md`](../awr2e44p-main/docs/雷达数据输出协议.md) 实现。"`。
  该行在 `docs/` 下 `../` = 仓库根，能解析；在 `release/v1.4.0/` 下 `../` = `release/`，落空。
- 修法：把链接换成仓库内路径文本，脚本一次写两处 → `updated docs/RELEASE-v1.4.0.md updated release/v1.4.0/RELEASE-v1.4.0.md`。
- 落库证据：`[main d2cf7d6] docs: v1.4.0 发布说明改用仓库内路径，release 副本链接不再指向不存在的目录`
  → `3 files changed, 3 insertions(+), 3 deletions(-)`。
- 双副本同步是既有做法（同会话第二次改文案时同一模式复现）：删除「CI tag 流水线」那段时同样是
  `updated docs/RELEASE-v1.4.0.md updated release/v1.4.0/RELEASE-v1.4.0.md`。
- 上一版可作对照：`git show fw-v1.3.0:docs/RELEASE-v1.3.0.md | rg -n '\]\('` 与 release 副本各自都无命中，
  随后 `=== identical? === SAME` —— 无链接 + 两份一致，正是这套写法成立时的样子。

**为什么**：`cp` 不改变文件内容，却改变了所有相对路径的解析基准。发布说明又恰好是被复制到发布目录的那类文档，
所以「在 docs/ 下能点开」不能推广到「在 release/vX/ 下也能点开」；而纯文本路径（`awr2e44p-main/docs/xxx.md`）
在两边都只是字符串，不会随目录深度失效。双副本则意味着任何一次改动都有两个写入点，漏一处就出现新旧文案并存。

**边界 / 反例**

- 切片把收尾的 `rg -n '\]\(' docs/RELEASE-v1.4.0.md || echo "no markdown links"` 输出截断了，
  **没有**直接看到 `no markdown links` 那一行；「已无相对链接」是由替换脚本 + 提交信息推得的。
- 两份副本「逐字节相同」只在 v1.3.0 上用 `=== identical? === SAME` 验过；v1.4.0 是靠同一脚本同时写两处，
  没有再跑 diff —— 若要求可复核，收尾应补一条 `diff docs/RELEASE-vX.md release/vX/RELEASE-vX.md`。
- 若发布目录与 docs/ 同深度（或文档只存在于一处），本条不适用；链接本身没问题，问题在「复制到不同深度」。
- 这不是「所有文档都别用链接」：只针对会被复制/搬动的发布说明类文档。

**失败信号（未来命中即该想起本条）**

- 发布说明在 `release/vX/` 里点链接跳到不存在的目录。
- 同一版本的两份发布说明文案不一致（一份已删掉某段，另一份还在）。
- 有人靠 `cp` 发布说明后手工改其中一份。
