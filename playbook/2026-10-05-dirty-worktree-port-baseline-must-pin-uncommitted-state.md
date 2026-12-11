---
id: dirty-worktree-port-baseline-must-pin-uncommitted-state
type: lesson
status: validated
scope: global
domain: verification
tags: [provenance, byte-identical, dirty-worktree, uncommitted, sha256, cross-repo-port]
triggers:
  - "从另一个仓库的工作树逐字搬入一批文件，要留下可复现基线"
  - "要声称『与源仓逐字节一致』，而源仓是带未提交改动的活工作树"
  - "基线清单只写 HEAD sha / 只靠事后 diff，源仓随后又变了（失败信号：分不清差异是搬入漂移还是源仓更新）"
  - "复核逐字搬入时，`diff` 与源工作树一致被当成可复现证据"
  - "要给别人复现一次跨仓搬入，却拿不出带逐文件 sha256 的基线清单"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e7-ba09-7475-af70-36a014d11e95
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [extraction-brief-provenance-baseline, dual-repo-copy-drift-fails-golden-first-diff, 2026-07-27-stash-patch-apply-check-freeze-uncommitted, doc-ledger-column-is-not-enforcement]
---

# 跨仓逐字搬入：基线清单要钉住源工作树的未提交状态 + 逐文件 sha256

**主张**：从另一个仓库**带未提交改动的活工作树**做「逐字搬入」时，可复现基线不能只有 `HEAD` sha，也不能只靠事后 `diff`——清单头部要写明「来源:<repo> 工作树 @ <HEAD sha> + N 个未提交修改」，并逐文件记 sha256。这样后来人才能把 `diff` 差异归因到「搬入漂移」还是「源仓自己又变了」。

**为什么**：`HEAD` sha 只钉住已提交层；源仓工作树里的未提交改动（本例 `../algommw` @ `c55fdff` + 17 个未提交修改）不在任何 commit 里，事后无法由 sha 重建。`diff` 与源工作树一致只能证明**那一刻**字节相同：源是活的，随时可能继续被改；没有 dirty 状态与逐文件哈希时，一次「对不上」既可能是搬入侧漂移，也可能是源侧更新，判不了。

**证据（本会话切片，命令 ↔ 结果逐字）**：

- `head -20 docs/baseline-manifest.txt` → `# P0 基线清单(2026-09-18)` / `# 来源:../algommw 工作树 @ HEAD c55fdff + 17 个未提交修改(2026-09-16 audit 之后的状态,与 legacy dylib 同源)` / `# 逐字搬入 co…`（切片在 120 字处截断）。
- 清单条目形如 `<行号>:<sha256>  <路径>`：`29:3168aa411548b7f329ef983236c51dadfccf5bce2f76ccc9806011d26c12081f  core/include/core/…` —— 逐文件哈希可与搬入物对账。
- `diff core/src/dpu/track/track.c ../algommw/core/src/dpu/track/track.c && echo "IDENTICAL"` → `IDENTICAL`（搬入物与源工作树当前字节一致，但这只覆盖「此刻」）。

**边界 / 反例**：

- 本会话只读到清单头部与一次 `diff` 结果；源工作树后来是否真的变过、清单是否被用于复现，切片里没有展开，本条不声称已经踩过「源仓变了」的返工。
- `diff` 一致本身仍有价值（证明此刻逐字节相同），本条反对的是把它当成「可复现基线」。
- 源仓是干净检出（无未提交改动）时，`HEAD` sha 足以定位，`+N 个未提交修改` 是多余字段——这个字段的必要性只在搬入源是 dirty 工作树时成立。
- 该清单是**记录溯源**，不是执行闸门：有没有 CI/hook 真在核这份哈希是另一个问题（见 related `doc-ledger-column-is-not-enforcement`）。

**失败信号（未来命中即该想起本条）**：

- 复核搬入一致性时只剩一条 `diff`；源仓 `HEAD` 没动但工作树被改过，判不出差异来自哪边。
- 基线清单头部只有 commit sha、没有未提交改动计数，或没有逐文件哈希。
- 别人要复现「搬入那一刻的字节」，能给出的只有「当时大概是……」。
