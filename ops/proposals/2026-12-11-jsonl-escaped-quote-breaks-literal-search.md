---
id: jsonl-escaped-quote-breaks-literal-search
type: lesson
status: candidate
scope: global
domain: forensics
tags: [rg, ripgrep, jsonl, transcript, json-escape, 引文核对, provenance]
triggers:
  - "在 pi/Claude 会话 jsonl 里按条目正文那句引文（含引号或反斜杠）做 rg -F 字面搜"
  - "条目正文/报告里能搜到的引文，在 session transcript 里零命中，差别只在 `\"` 与 `\\`（失败信号）"
  - "从 rg 输出里抄下来的引文带回转义（`\\\"` / `\\\\0`），写进条目后下次再搜又搜不到自己"
  - "复核『这条引文在会话记录里是否存在』，准备拿零命中判条目造假或证据不成立之前"
  - "要把 transcript 里的原文片段当硬证据写进条目、审计报告的 quote 字段"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2dd3-7257-880b-a84b60da3335
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [rg-o-window-search-in-jsonl-transcripts, transcript-absence-claim-must-search-thinking-blocks, forensic-grep-self-hit-current-session, located-quote-claims-must-be-grepped-in-source]
---

# jsonl 里的引号/反斜杠是 JSON 转义形态：按可读引文直接 `rg -F` 会零命中，要切到不含 `"` 与 `\` 的片段

**主张**：会话 transcript 是 JSON 序列化后的文本，原文里的 `"` 在文件里是 `\"`、`\` 是 `\\`（`\n`/`\t` 同理）。所以拿一条"人读形态"的引文（例：`found "\0" byte`）去 `rg -F` 字面搜，**必然不匹配**——不是语料里没有这句话，而是它在语料里的字符序列多了一层反斜杠。核对引文时要切到**不含 `"` 和 `\` 的最短独特片段**（例：`binary file matches`、`offset 287430`），或搜转义后的形态。

**为什么**：`-F` 是逐字节字面匹配，"引号前面多一个 `\`"就足以让整条 pattern 落空；而这条 pattern 里只要**跨过一个被转义的字符**（`found ` 之后紧跟的是 `\`，不是 `"`）就断了。反过来，不含被转义字符的片段总是能命中，这也是同一批检索里"有的 pattern HIT、有的 MISS"的真实原因——不是有的主张真、有的假。更隐蔽的是**二次转义**：从 rg 输出里抄 quote 写进条目，条目里存的就是 `\"`/`\\0` 形态，下次再拿它回搜语料，仍然对不上。

**证据（本会话切片，命令 ↔ 结果）**：

- 命令按可读形态写了含引号+反斜杠的 pattern：
  `for a in 'found "\0" byte' 'offset 8654' 'binary file matches'; do echo "=== $a"; rg -Fl -F -- "$a" ~/.pi/agent/sessions ~/.claude/projects 2>/dev/null; done`
  切片该段输出为 `=== found "\0" byte === offset 8654 /Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev--/2026-12-11T06-13-26-611Z_01a26…`——第一条 pattern 后面没有列出命中文件，列文件的是后面两条（见下"边界"，这行被切片截断）。
- 同一条主张的终值（末条 assistant / python 落盘行）里，quote 是转义形态：
  `{"path":"lessons/2026-09-30-rg-a-when-text-file-has-nul.md","verdict":"PROMOTE","quote":"binary file matches (found \"\\\"\\\\0\\\" byte around offset 287430)","session":"/Users/zodyne/.pi/agent…`
  即语料里的原文是 `found \"\\0\" byte`，与命令里那条 `found "\0" byte` 逐字不同。
- 反面对照：同一批能命中的固定串都不含 `"` 或 `\`——`rg -Fl -F -- 'privoxy' …` → `…/--Users-zodyne--/2026-10-08T01-34-59-637Z_01a11926-…jsonl`；`rg -Fl -F -- "socksio' package is not installed" …` → `…/--Users-zodyne--/2026-09-18T04-37-41-094Z_01a0b2ce-…jsonl`（只含单引号，JSON 不转义它，所以命中）。
- 反向印证"抄出来的引文带回转义"：`rg -o -a -- '.{0,80}offset 8654.{0,80}' <当前会话>` → `命中。\n\n## 为什么\n\n「文本语料」不等于「没有 NUL 字节」… 在 offset 8654 处混了一个 \\0 …`（窗口里 `\\0` 就是转义后的形态）。

**边界 / 反例**：

- 零命中只能归因到"转义层使字面串不匹配"，**不能**据此判"该主张在语料里没有证据"或条目造假——缺证据 ≠ 反证。
- 切片把上面那条命令的输出压成一行并截断（`=== found "\0" byte === offset 8654 /Users/…`），"第一条 pattern 零命中"是对该行形态的判读，不是完整输出；能独立成立的是 quote 的转义形态（逐字在切片里）与"含 `"`/`\` 的整句模式无法与 `\"`/`\\` 形态连续匹配"这一机制。
- 只在 pattern **跨过**被转义字符时失效：只搜 `"` 或只搜 `\` 仍能命中（它们是子串）；以转义字符**开头**的 pattern（如 `\code{…`）也常能命中，因为语料里的 `\\code` 含 `\code` 这个子串——不要由此推断"转义无关"。
- 绕法有三条：切不含 `"`/`\` 的片段（首选，可复核）；用能吸收可选反斜杠的正则（`\\?"`）；或对文件先做一层 JSON 解码（`jq -r` / `python3 -c 'json.loads'`）再按原文搜。
- 同族但不同机制：jsonl 里用窗口正则裁上下文时，窗口边界会把 `\n` 切成裸露的 `n`（见 `ops/proposals/2026-12-11-jsonl-window-boundary-yields-stray-n.md`）——那条讲裁剪，本条讲字面匹配。

**失败信号（未来命中即该想起本条）**：

- 条目正文里能 grep 到的引文，在 transcript 里 `rg -F` 零命中，肉眼一比差别只在 `"` vs `\"`。
- 因为一条含引号/反斜杠的 pattern 没命中，就判"这条经验没有原始证据"或"引文是编造的"。
- 写进 quote/evidence 的字符串本身就带 `\"`/`\\`，下次核验时又搜不到自己。
