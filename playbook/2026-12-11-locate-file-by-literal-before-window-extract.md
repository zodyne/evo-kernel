---
id: locate-file-by-literal-before-window-extract
type: lesson
status: validated
scope: global
domain: forensics
tags: [rg, ripgrep, jsonl, transcript, corpus, provenance, false-negative]
triggers:
  - "手上有一个待核对的主张/引文，要在 ~/.pi/agent/sessions 与 ~/.claude/projects 里找它的原始证据段"
  - "直接对『应该是这个会话』的文件裁窗口，零输出，准备判『这条主张在语料里没证据』（失败信号）"
  - "想省一步，跳过找文件、按 session id 或目录名猜 transcript 路径后再搜"
  - "一批关键词要在几百个会话 jsonl 里定位来源，却不知道命中落在哪个文件哪棵树"
  - "同一个关键词在 pi 树零命中，怀疑它在别处（或相反）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-3085-7257-880b-a8560f471d01
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [rg-o-window-search-in-jsonl-transcripts, candidate-review-source-uuid-on-disk, claude-session-artifacts-locate-stray-script]
---

## 主张

语料取证要**先定位文件、再裁窗口**，别先猜文件。顺序是：①`for a in "字面1" "字面2"; do echo "### $a"; rg -Fle "$a" ~/.pi/agent/sessions ~/.claude/projects; done` 拿到"哪个字面命中哪个文件"的清单（`-F` 字面、`-l` 只列文件、多个 `-e` 或循环逐个试）；②只对清单里命中的文件跑 `rg -o '.{0,N}字面.{0,M}'` 取上下文。跳过①直接对"我以为它在这个会话里"的文件裁窗口，空 stdout 只说明"这个文件里没有/窗口太紧"，**不能**升级成"语料里没有证据"。

## 为什么

证据落在哪个文件是**不确定的**，而且往往反直觉：同一次工作可能先由 Claude Code 跑过、再由 pi 接着做，两个 harness 各存一份 transcript（`~/.claude/projects/<cwd-slug>/<uuid>.jsonl` 与 `~/.pi/agent/sessions/<cwd-slug>/<ts>_<uuid>.jsonl`），关键词只出现在其中一棵树里。`-l` 阶段极便宜：每条字面只输出文件路径，一次就能把"命中/未命中"和"落在哪棵树"同时定下来；反过来，先裁窗口则是把两条本可分离的信息（文件是否存在该字面、窗口是否够宽）压进同一个空输出里，事后无法区分。

## 证据（本会话命令 ↔ 结果，逐字）

1. 先猜文件 + 裁窗口 → 空：
   ```bash
   cd ~; rg -o -- '.{200}for i = 20.{200}' \
     /Users/zodyne/.claude/projects/-Users-zodyne-Dev-SPC865/f6877b61-317c-4600-b77e-4a1ad6f3580c.jsonl | head -8
   ```
   ↳ `(no output)`
2. 改为按字面在**两棵树**里定位：
   ```bash
   cd ~; for a in "for i = 20" "awr294x_spc865_v1" "workspace-copy" …; do echo "### $a"; rg -Fle "$a" ~/.pi/agent/sessions ~/.claude/projects; done
   ```
   ↳ `### for i = 20` → `/Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev-spc865-adc--/2026-09-17T01-26-39-450Z_01a0acf9-125a-7…`
   即命中文件在 **pi 树**，不是第 1 步猜的 claude 树文件。
3. 对定位到的文件再裁窗口，拿到原文：
   ```bash
   cd ~; rg -o -- '.{120}for i = 20.{120}' /Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev-spc865-adc--/2026-09-17T01-26-39-450Z_01a0acf9-125a-77c1-a…
   ```
   ↳ `验证）\n\n| 路径 | 定位 |\n| --- | --- |\n| `awr294x_spc865_v1.m` | 最早的 MATLAB 参考实现。**最不安全的一版**：依赖本机字节序、不校验帧头、只做 flag 集合校验、固定 …`

同批还有独立的第二例：`rg -o -- '.{0,200}bin0/bin3.{0,300}' <某个 claude projects jsonl> | head -5` ↳ `(no output)`，而 `rg -o -- '.{0,250}bin0/bin3.{0,300}' /Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev-ucm221--/2026-09-10T05-40-46-103Z_01a089d5…` 命中（输出含 `\\subsection{距离门：固定 bin 3 的必要性}`）——同一批核证据里，"猜错树/猜错文件"发生过不止一次。

## 边界 / 反例

- 第 1 步的空输出**不能单独归因**于"文件不对"：它也可能来自窗口过紧（`.{200}` 要求前文 ≥200 字符，见 related 的 `rg-o-window-quantifier-must-be-optional`）。本会话没有做单变量拆分，本条主张的依据是**序列**（猜文件→空；`-l` 定位→命中在另一棵树；再裁窗口→拿到原文），不是那一条空输出的成因判定。
- `-l` 阶段只给文件清单，**不给性质**：命中文件可能是索引/复核会话在转述条目，而非原始工作会话。要不要把它当证据段，得进第 2 步读窗口内容再判（见 related 的 `candidate-review-source-uuid-on-disk`）。
- 有 `source: session:<uuid>` 的条目，第一步应换成按 UUID 定位会话文件（同上 related 条）；本条覆盖的是"手上只有主张/引文、没有可信 UUID"的情形。
- `-F` 在这儿是必须的（字面含 `(`、`|`、`\` 时按正则会报错或静默变义）；但 `-F` **不能**与 `.{N}` 窗口同时用（见 `rg-f-flag-kills-context-window-pattern`），所以两阶段必须分开跑。
- 语料两树都在 `-l` 里显式列出即可，别用无路径递归扫描——会被 bash-guard 以「递归扫描代价失控」拦下（本会话实测被拦过一次）。

## 失败信号（未来命中即该想起本条）

对某个"应该是这个会话"的文件裁窗口得到空，正要写"语料里没有"；一次取证里出现"换了个文件才搜到"却没有先跑过 `-l`；报告写"全语料无命中"而实际只搜过一棵树/一个文件。
