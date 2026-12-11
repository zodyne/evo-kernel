---
id: claim-pair-cooccurrence-intersect-per-file
type: lesson
status: validated
scope: global
domain: forensics
tags: [rg, ripgrep, evidence, corpus, co-occurrence, verification]
triggers:
  - "要核的主张需要两个事实同时成立（『X 是独立仓库』+『X 被 gitignore』、『命令跑了』+『工作区干净』），准备分别搜两个关键词"
  - "分别对 A、B 跑 rg -F -l 得到两份文件清单，再靠肉眼比路径取交集"
  - "A 的命中文件有十几个、B 的命中文件也有一堆，说不清哪个会话同时含两者（失败信号）"
  - "复核 / 蒸馏取证时要把『某条主张有原始证据段』落到一个具体会话文件上"
  - "在 ~/.pi/agent/sessions 与 ~/.claude/projects 里按字面定位后，需要确认两个字面落在同一个 transcript"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2e45-7257-880b-a84c6c21347a
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [locate-file-by-literal-before-window-extract, review-batch-transcripts-echo-lesson-text-across-dates, jsonl-escaped-quote-breaks-literal-search]
---

# 需要两个事实同时成立的主张，用「A 的 -l 清单 → 逐文件 rg -qF B」求交集，别分别列两份清单再目测

## 主张

当一条主张的支撑需要**两个事实落在同一个会话文件里**（例：`libsuc221` 是独立 git 仓库 **且** 外层 `working tree clean`；或 `libsuc221` **且** 它有 `被忽略` 的说明），取证写法是先把第一个字面定位成文件清单，再对清单里每个文件原地测第二个字面：

```bash
for f in $(rg -F -l -- "字面A" ~/.pi/agent/sessions ~/.claude/projects 2>/dev/null | grep -v <当前会话id>); do
  if rg -qF -- "字面B" "$f"; then echo "BOTH: $f"; fi
done
```

只打命中文件的路径（`rg -qF` 的退出码就是判据，不产生窗口输出）。**不要**分别对 A、B 各跑一次 `-l` 再把两份路径清单取交集：A 的命中往往有十几个（同一工作跨 pi / claude 两棵树各存一份），两份清单都长时肉眼比对必然漏，而且无法区分"两个事实分别在两个会话里成立"和"同处一个会话"。

## 为什么

文件维度是这两个事实唯一共同的坐标。A 的 `-l` 清单又便宜（每字面只输出路径），于是"是否同现"这件事可以在不读任何内容的前提下被机械裁定；一旦改成两份清单目测，判据就退化成印象：A 在十几个文件里命中、B 在另外几个文件里命中时，很容易挑一个"A 命中且看着像"的文件去裁窗口，然后把它当证据写进结论——而那个文件里其实没有 B。反过来若 B 只出现在另一个会话，交集为空本身就是结论（"这两个事实没有被同一个会话同时记录"），这比把两个半证据拼起来诚实。

## 证据（本会话切片，命令 ↔ 结果）

1. 第一次交集（第二谓词在切片里被截到 `working tree cle…`）：
   ```bash
   for f in $(rg -F -l -- "libsuc221" ~/.pi/agent/sessions ~/.claude/projects 2>/dev/null | grep -v 01a263bc); do
     if rg -qF -- "working tree cle…
   ```
   ↳ `BOTH: /Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev-suc221-pointcloud-2.0--/2026-09-20T03-52-04-147Z_01a0bcf1-4733-…`（唯一一条，其余 A 命中文件全被排除）
2. 第二次同形调用，换第二谓词（`被忽略`，切片里还带一个 `|| rg …` 的备用谓词）：
   ↳ `HIT: /Users/zodyne/.pi/agent/sessions/--Users-zodyne-prism--/2026-12-10T01-46-07-282Z_01a25da1-1432-7232-9400-…`
3. 对交集文件读窗口，确认命中的就是主张本身：
   `rg -o -- '.{200}libsuc221.{150}' /Users/zodyne/.pi/agent/sessions/--Users-zodyne-Dev-suc221-pointcloud-2.0--/2026-09-20T03-52-04-147Z_01a0bcf1-…jsonl`
   ↳ ``ere's a `build/` and `data/` — probably gitignored.\n\nAlso the branch is `feat/closed-form-filter`, main is at 2703c3e.``
4. 引文最终落到具体文件上复核计数：
   `rg -Fc -- 'libsuc221/` 是独立 git 仓库且已 gitignore' …/--Users-zodyne-prism--/2026-12-10T01-46-07-282Z_01a25da1-…jsonl`
   ↳ `1`

第 1、2 步在同一批取证里各执行一次，都把 A 的多文件命中收敛到**单个**文件；第 3、4 步说明收敛到的文件里确实有主张的原文，不是空交集。

## 边界 / 反例

- 两次调用的第二谓词在切片里都被截断（`working tree cle…`、`被忽略 || rg …`），**逐字复现需回原 jsonl**；本条的判据是"逐文件测 B"这个结构，不是那几个谓词的完整文本。
- 本会话**没有**跑对照组（分别 `-l` A、B 再人工比对），所以"目测清单会漏"是从 A 的命中文件数（同批 `rg -F -l` 在 pi / claude 两棵树共返回十余个 `libsuc221` 命中、其中含 prism、spc865-adc、suc221 等多个项目名）推出的机制性理由，不是实测对比。
- 交集只回答"同现"，不回答"这条 B 是原始工作现场还是别处转述"：复核 / 审阅类会话的正文会逐字抄条目原文（见 related 的 `review-batch-transcripts-echo-lesson-text-across-dates`），所以命中 BOTH 之后仍要读窗口内容判定性质。
- 交集为空 ≠ 主张为假，只说明"没有一个会话同时记录了两半"；此时结论应是"证据不可追溯 / 留 candidate"，不是判错。
- `rg -qF` 走字面匹配：字面里含引号、反斜杠、转义换行时，文件里的 `\"` / `\n` 编码会让它零命中（见 related 的 `jsonl-escaped-quote-breaks-literal-search`）；此时交集偏小是编码造成的假阴性，不是"没同现"。
- 循环里必须排除当前会话（`grep -v <当前会话id>`），否则本会话自己 `cat` 过的条目正文会成为 BOTH 的来源之一。

## 失败信号（未来命中即该想起本条）

- 一次取证里同时出现两条 `rg -F -l`，而结论靠"这两个清单里都有某个路径"。
- 复合主张只被证明了一半（A 有、B 没被测），却被写成"语料支持"。
- 交集命中的文件读窗口后，B 的含义与主张要求的不一致（同现的是别处的转述或同名不同物）。
