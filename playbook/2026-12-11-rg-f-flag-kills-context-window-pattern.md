---
id: rg-f-flag-kills-context-window-pattern
type: lesson
status: validated
scope: global
domain: forensics
tags: [rg, ripgrep, fixed-strings, context-window, false-negative, jsonl]
triggers:
  - "用 rg -o '.{N}关键词.{M}' 在会话 jsonl / 日志里抓命中前后文，同时顺手加了 -F 想让关键词按字面匹配"
  - "rg 带 -F 且 pattern 里含 .{N} 窗口：命令零输出、rc=1，据此准备下『这段文字不存在』的结论（失败信号）"
  - "想同时要『字面匹配』和『前后文窗口』——把用户原样粘贴的片段（含括号/竖线/点号）塞进窗口正则"
  - "同一条 search helper 既用于纯字面命中（rg -F -l）又用于窗口取证（rg -o '.{N}…'），两种调用混在一起"
  - "取证时先得到『无命中』，换掉命令行写法后同一个文件立刻命中"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-2f29-7257-880b-a85167577389
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [rg-o-window-search-in-jsonl-transcripts, rg-literal-marker-needs-f-flag, forensic-grep-self-hit-current-session]
---

# `rg -F` 与上下文窗口正则互斥：`-F` 一加，`.{N}pat.{M}` 退化成字面串，零输出且 rc=1

**主张**：`rg -o '.{200}关键词.{200}'` 这类"定长窗口"取证写法，**不能**同时带 `-F`。`-F`（`--fixed-strings`）把整个 pattern 当字面串，于是 `.{200}`/`.{200}` 里的点号和花括号都成了要逐字匹配的字符——除非文件里真的存在 `.{200}关键词.{200}` 这串字符，否则**必然零命中、rc=1**。失败形态与"关键词不存在"完全一样：stdout 空、无报错。取证时这一条被读成否定证据（"这段文字不在语料里"），而实际上同一个文件换个写法立即命中。

**为什么**：`-F` 与窗口正则是两个互斥的需求——前者要"别解释元字符"，后者靠元字符定义窗口长度。习惯上 `-F` 常被无脑加上（搜 UUID / 原样粘贴的片段时确实该加，见 related 的 `rg-literal-marker-needs-f-flag`），一旦这条习惯泄进窗口取证调用，唯一变量 `-F` 就静默把整条命令变成"搜一个不可能存在的长字符串"。它不报错、不改退出码语义（1 = 无匹配，与真无匹配同码），所以在批量取证里既看不出也测不出，只能靠"同文件换写法复现"这一招自证。

**证据（本会话命令 ↔ 结果，逐字）**：

1. 带 `-F` 的窗口取证（目标文件为 `~/.claude/projects/-Users-zodyne-Dev-afm761-dev/0a757bf0-a5f9-43ef-b5f3-25c177e734ec.jsonl`）：
   ```bash
   rg -o -F --glob '!2026-12-11T0*' -- '.{200}from slide2.xml.{200}' <该文件>
   ```
   ↳ `(no output)`
2. 同一个文件、同一段字面，去掉 `-F` 并把窗口改成 `.{0,180}`：
   ```bash
   rg -o '.{0,180}from slide2\.xml.{0,180}' <该文件>
   ```
   ↳ `ing one you just wrote.\n- **Never copy a slide file by hand** — \`add_slide.py\` does every registration a new slide need…`

   即文件里**确实**有 `from slide2.xml`；第 1 步的空输出是 `-F` 造成的假阴性，不是"没有"。
3. 旁证：本条会话里同类窗口调用（不 `-F`）是主力取证手法，几乎每次都拿回窗口文本，例如
   `rg -o '.{0,250}make C…' <jsonl>` ↳ `examples/xxx\`）若有自己的 Makefile，在里面跑顶层项目的构建命令会得到这个迷惑性输出…`。

**边界 / 反例**：

- 第 1、2 步同时改了 `-F` 和窗口上界（`{200}` → `{0,180}`），**不是严格的单变量对照**。判 `-F` 为因的依据是机制（`-F` 下 `.{200}` 是字面量，这类 pattern 不可能命中），而不是只靠这两条命令的差异；要严格对照需再跑一次 `rg -o -F -- '.{200}from slide2.xml.{200}'` 与 `rg -o -- '.{200}from slide2.xml.{200}'`（本会话未做）。
- 反过来，`-F` 在**不含元字符**的 pattern 上是对的、且更快：单纯 `rg -F -l <uuid>` 找源会话文件不受本条影响（见 related 的 `rg-literal-marker-needs-f-flag`）。
- 需要"字面匹配 + 前后文"的正解有两条：①去掉 `-F`，把字面里的元字符转义（`.`→`\.`，`(`→`\(` 等）；②保留 `-F` 只搜裸字面（不带窗口），窗口另用 `rg -A/-B`——但在 NDJSON 上 `-A/-B` 会倒出整条记录，见 related 的 `rg-o-window-search-in-jsonl-transcripts`。
- 本条不解决"命中≠事实"：窗口命中仍可能是别处转述（见 related 的自命中条）。

**失败信号（未来命中即该想起本条）**：一条 `rg` 命令里同时出现 `-F` 和 `.{`；窗口取证返回空而你正要把它写成"语料里没有"；同一条搜索在别人的命令里能命中、在你的命令里不能。
