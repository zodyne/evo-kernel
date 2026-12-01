---
id: cited-artifact-must-exist-on-disk
type: lesson
status: candidate
scope: global
domain: review
tags: [audit, citation, artifact, existence-check, fabrication]
triggers:
  - "复核一份把磁盘产物（JSON/日志/截图等）当证据引用的结论、审查报告或审计报告"
  - "报告写『某产物显示/记录 X』，但没人对被引产物文件本身跑过 find/ls"
  - "被引产物名 find / rg 零命中，报告却把它当实测证据（失败信号：引用可能凭空生成）"
  - "审计对拍/验收结论，要把报告点名的产物与产物目录实际清单对账"
  - "被引产物名对不上磁盘时，需要回生成脚本确认实际产物名与运行矩阵"
created: 2026-10-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3e6-c84d-7475-af70-369b4f6e163d
last_verified: 2026-10-05
superseded_by: null
schema_version: 1
related: [located-quote-claims-must-be-grepped-in-source, doc-metric-command-artifact-target-mismatch, docs-code-path-refs-existence-scan, secondhand-position-citations-must-be-recomputed]
---

# 被引产物先证明它在磁盘上存在，再谈它记录了什么

**主张**：复核一份引用磁盘产物（JSON/日志/截图等）作证据的结论/报告时，第一道动作是对**每个被引产物名**做存在性核验（`find` / `ls` 对应目录），而不是先采信报告对它的描述；产物名在磁盘上不存在时，该条引用属于凭空生成或张冠李戴，必须换真实产物重做对账。产物名对不上时，再回**生成它的脚本/工具**（gate 脚本的 run 行、工具的 usage / 参数解析）反查实际产物名，别只凭报告里的名字下"没跑过"的结论。

**为什么**：文本引文造假靠回源 grep 能抓到（见 related `located-quote-claims-must-be-grepped-in-source`），而"产物证据"更隐蔽——产物内容不在报告里，读者无法凭肉眼判断它是否存在；报告写"某产物显示 X"时，X 可能来自作者的推断甚至虚构，而文件从未落盘。文件名/路径看上去越具体，越容易被直接复制进下一步分析而跳过核验。

**证据（本会话切片，命令 ↔ 结果逐字）**：

- 复核对象是另一位 agent 对方案文档的符合性审计结论（`contradicted, major`）。末条 assistant：`**Verdict: `confirmed`** — the agent's conclusion (`contradicted`, `major`) holds; I reproduced it independently. But I found one of its cited artifacts to be fabricated, and corrected it.`
- 被引产物的存在性核查：
  - `find . -name '*synth_reinit*' -not -path './.git/*'` → 无命中；`rg synth_reinit`（排除 `.git/build/.cache`）→ 无命中。
  - `ls -la build/parity/ | rg synth` → 目录里实际存在的是 `afm761_synth.json` 等其它名字。
- 回生成侧确认实际产物与运行矩阵：
  - `grep -n 'reinit\|Reinit\|bReinit\|ulReinitAt\|synth' tools/parity/main.cpp` → usage 行含 `(--capture <dir> | --synth <N>) [--reinit-at <K>] [--max-frames <N>] [--json <out>]`。
  - `grep -n --reinit-at tools/parity/gate.sh` → `37:run sr61_reinit       --cfg "$OUT/sr61.cfg" ...`；`grep -c '^run ' tools/parity/gate.sh` → `6`。
- 程序化读取真实产物对账（`python3` 逐个读 `build/parity/*.json`）→ `afm761_capture.json frames=1000 reinits=0 bytes_diff_total=0 status_mismatches=0 ok=True`、`afm761_reinit.json frames=300 ...`。

**边界 / 反例**：

- 产物名零命中 ≠ 对应行为没发生：`sr61_synth_reinit` 在磁盘上不存在，只能判"报告引用了不存在的产物"；该场景是否跑过要对生成脚本的 run 行与工具参数，或对真实产物内容另判。
- 本条的"捏造"归因来自复核者末条结论；切片里可硬验的是存在性零命中（命令 ↔ 结果）。
- 不替代对产物**内容**的核对（数值、状态字段），也不替代引文文本的 grep、计数/行号的复算——那些各有专条（见 related）。

**失败信号（未来命中即该想起本条）**：

- 报告里的产物路径被直接复制进分析或提案，没人对它跑过 `find`/`ls`。
- 用 `build/parity/*.json` 这类 glob 汇总时，报告点名的那个文件其实不在 glob 结果里。
- 复核结论写着"证据已核对"，但通篇没有一条针对被引产物的存在性检查命令。
