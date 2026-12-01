---
id: gate-self-hit-when-documentation-describes-the-violation
type: lesson
status: candidate
scope: global
domain: verification
tags: [gate, self-hit, false-positive, documentation, pattern, audit]
triggers:
  - "给一个内容闸门加判据，它却把某份**说明性文档**判成违规"
  - "文档里写了如何检测/清除某类坏内容，闸门随即报错"
  - "用子串/正则匹配来判'有没有某坏东西'，发现分不清有与提到"
  - "闸门误报后想再加一条排除名单"
created: 2026-09-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:2a5c9cfe-7ff2-46f2-800e-c160ffe842a5
last_verified: 2026-09-22
superseded_by: null
schema_version: 1
related: [grep-lint-gate-calibrate-before-enforce, substring-matcher-cannot-tell-exec-from-mention, evidence-grade-is-command-record-not-observed-wording]
---

# 闸门自命中的第二种形态：**文档在描述这个违规**时也会被闸门打中

**主张**：内容闸门（grep/正则判「有没有某类坏东西」）的自命中不止「**闸门脚本自身文本**」这一种；
更难防的是第二种 —— **运维文档/交接说明里描述如何检测、清除这类坏东西的文字**，会被同一判据打中。
本次两个都踩了，且**修法不同**：脚本自身 → 加排除；文档描述 → **把判据从「描述性词」收紧到「被检对象的特征」**
（加排除名单在这条上是死路 —— 文档只会越写越多）。

## 证据（2026-09-22 本会话，命令 ↔ 结果）

新增的 `doctor` 第 19 项（§4.4：被跟踪文件不得含 prompt 明文终端录制）当晚**自命中两次**：

```
第一次：  [FAIL] 19. … : bin/evo          ← 判据的正则字面量与注释就在源码里
第二次：  [FAIL] 19. … : README.md        ← 我给 README 写了「如何从 git 历史清除这些文件」的说明
```

第二次命中行是**我写在那段说明里的清除命令本身**：
`git rev-list --objects --all | grep -E 'vpn-shell|local-command-caveat'`
—— **修法的文档绊倒了修法**。

**修法**（把判据从「说法」改成「画面」）：

| 原模式 | 现模式 | 理由 |
|---|---|---|
| `local-command-caveat`（裸词） | `<local-command-caveat>`（带尖括号的标签） | 录制里它是 XML 标签；文档里通常只写裸词 |
| `^╭─── Claude Code v` / `^❯ ` / `^⏺ ` | 不变 | 行首的**终端画面字符**，文档里几乎不可能行首出现 |

两个方向都加了断言守着：真录制文件 → FAIL；纯文档提到裸词 → PASS。

## 判据

1. 闸门误报时**先分类**：命中在**实现**里（脚本/测试自身）还是**文档**里？
   前者加自排除（成本固定，实现文件数有限）；后者**必须改判据**，因为文档无界。
2. 把判据从**描述性词**换成**被检对象的特征**：行首锚点、成对标签、结构标记，
   而不是那个东西的**名字**。判据问的应该是「**这里有一份 X 吗**」，不是「**这里提到 X 吗**」。
3. 加断言时**两个方向都要测**：正例（植入真货 → 该报）与反例（只写描述 → 不该报）。
   本次两条断言各写过一次笔误（把状态标签 `[PASS]/[FAIL]` 写在标签**之后**，而实际输出是**之前**）——
   断言本身也是代码，也要按「先跑一遍看真实输出」来写。

## 边界 / 反例

- 收紧判据的代价是**漏报面变窄**：`<local-command-caveat>` 只在录制里以标签形态出现；
  若某天真有录制只含裸词，本条判据会漏。这是**有意的取舍**（假阳性的代价是训练人忽略闸门），
  但要在注释里写明这个代价。
- 与 `grep-lint-gate-calibrate-before-enforce` 是递进关系：那条讲「新闸门上线前要拿现有树校准、
  处理三类误报」；本条补上「**第四类误报**：文档描述该违规」，并给出与前一类不同的修法。
