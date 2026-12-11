---
id: rg-o-window-quantifier-must-be-optional
type: lesson
status: candidate
scope: global
domain: forensics
tags: [rg, ripgrep, jsonl, transcript, context-window, false-negative]
triggers:
  - "在会话 jsonl / 单行超长日志里用 `rg -o '.{N}关键词.{M}'` 裁命中前后文取证"
  - "同一条窗口命令对某个文件零输出，换宽松写法（或换个文件）同一个字面立刻命中（失败信号）"
  - "一批取证里窗口有时写 `.{200}pat`、有时写 `.{0,200}pat`，命中结果互相对不上（失败信号）"
  - "准备把窗口搜索的空 stdout 写成『语料里没有这段文字 / 该主张无证据』"
  - "窗口要贴到命中点、又不知道命中点离行首/行尾有多远"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a263bc-3085-7257-880b-a8560f471d01
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [rg-o-window-search-in-jsonl-transcripts, rg-f-flag-kills-context-window-pattern, jsonl-window-boundary-yields-stray-n]
---

## 主张

窗口取证的**两侧量词必须是可选形式**：`.{0,N}`，不是 `.{N}`。`rg -o '.{400}字面.{400}'` 要求该行命中点**之前**至少 400 字符、**之后**至少 400 字符；任一侧不足就整条不命中。而在 NDJSON 里（一条记录一行），命中点常常离行首或行尾很近——于是命令**零输出、rc=1**，形态与"这段文字不存在"完全一样。

## 为什么

这是量词语义，不是搜索能力：`.{N}` 与 `.{N,M}` 是"至少/至多 N 个字符"的义务，`.{0,N}` 才是"最多 N 个、可以一个都没有"。写法上只差一个 `0,`，后果却是**静默假阴性**——没有报错、没有警告，退出码与真无匹配同为 1。在这一条上，取证者最容易得出的错误结论是"该主张在语料里搜不到"，而实际上一个字面都不需改，只把 `{400}` 改成 `{0,300}` 就命中了。

## 证据（本会话命令 ↔ 结果，逐字）

同一条 pi 会话文件（`~/.pi/agent/sessions/--Users-zodyne-Dev-afm761-dev-awr2e44p-main--/2026-12-08T08-56-28-857Z_01a254de-…`）、同一个字面 `fafefe8`，两条命令唯一差别是窗口量词形式与宽度：

1. 必选窗口：
   ```bash
   rg -o -- '.{400}fafefe8.{400}' <该文件> | head
   ```
   ↳ `(no output)`
2. 可选窗口：
   ```bash
   rg -o -- '.{0,300}fafefe8.{0,300}' <该文件> | head
   ```
   ↳ `ndf22834 release: v1.0.0 改为 CP_ADC 已验证版本（镜像 1218b798）\nb96ae38 release: AFM761 CCM 1 MHz baseline v1.0.0\n8e1564c build(`

即文件里**确实**有 `fafefe8`，第 1 步的空输出是窗口量词过紧造成的假阴性。同批取证里可选形式基本每次都拿回窗口文本（如 `rg -o -- '.{150}恢复后.{150}' <本会话 jsonl>` ↔ `atlab/awr294x_spc865_v1.m archive/matlab-baseline/workspace-residue/…`），说明手法本身对，错的是量词形式。

## 边界 / 反例

- 第 1、2 步同时改了两件事（前导 `.{400}`→`.{0,300}`、宽度 400→300），**不是严格的单变量对照**；判因为"窗口过紧"的依据是机制（`.{400}` 要求该行命中点前后各 ≥400 字符），要严格对照需补跑 `rg -o -- '.{0,400}fafefe8.{0,400}'`（本会话未做）。
- 可选量词同样会漏：`.{0,300}` 后面的部分在行尾就截短了，所以窗口文本可能半句断开——要完整句子/整条记录还得补 `sed -n '<行>p'` 或 jq。窗口宽度只决定"看得见多少"，不决定"是否命中"（这一点 `.{0,N}` 与 `.{N}` 才是本质差别）。
- 本条只管量词形式，不管另外两个同源假阴性：`-F` 与窗口正则互斥（见 related 的 `rg-f-flag-kills-context-window-pattern`）、窗口起点落在转义序列第二字节产生悬挂 `n`（见 `jsonl-window-boundary-yields-stray-n`）。
- 命中不等于事实：窗口文本可能是别处引用（见 related 的 `rg-o-window-search-in-jsonl-transcripts` 边界）。

## 失败信号（未来命中即该想起本条）

一条窗口命令里出现 `.{数字}` 而不带 `0,`；取证时对同一字面"换个文件再试"却没想到先松窗口；批量取证脚本里窗口宽度/形式不统一，导致两次跑同一个关键词的命中集合对不上。
