---
id: craft-blocks-get-50-block-pages-output-cap
type: lesson
status: validated
scope: global
domain: craft
tags: [craft, mcp, blocks, pagination, output-limit, verification]
triggers:
  - "用 Craft MCP blocks get 读取长文档逐块校验，读到某一页就报超出工具输出上限"
  - "想把 Craft 文档全文拉回来做 diff/核对，blocks get --help 里找不到 offset/limit/page-size"
  - "Craft 文档有几百个块，需要分页读取并确认每页块数"
  - "验证 Craft 导入结果时，一次 blocks get 拿不全内容（失败信号：第 N 页调用报错）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24f04-dfbb-72e5-a4dc-80e087fb0611
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [craft-blocks-depth1-empty-not-empty-doc, craft-api-block-insert-chunking]
---

# Craft `blocks get` 按 50 块分页：页大小按字符算，某页可能直接撞上工具输出上限

## 主张

Craft MCP 的 `blocks get` **每页 50 个块**，且 `--help` 里没有 offset / limit / page-size / filter / ID-list 参数
（分页走 cursor）；页的输出体积按**字符**算，和块数不成比例——本次第 1–4 页各 50 块都校验通过，
第 5 页返回 65,325 字符，直接超出工具输出上限，调用方只能停在那里。
所以「读完整篇文档再判定」这个验证策略在长文档上不成立：要按页推进，并显式报告覆盖到第几页。

## 为什么

块数上限只约束结构条目，不约束每块的文本长度；一篇含代码块/表格的文档，50 块可能是几十万字符。
超出上限时工具会把结果转存而不是内联返回，脚本拿到的是「报错 + 转存提示」，不是内容；
如果验证脚本把「这页没返回」当成「内容不匹配」或「文档为空」，就会得出完全相反的结论。

## 证据（切片命令 ↔ 结果）

- 分页实测（第 1 轮）：
  `python3 /tmp/prism-craft-verify-pages-20261207.py` →
  `✗ Craft client: 第五页的调用报错了，所以我停在这里，没有再调用别的命令。 - 第 1–4 页：都校验通过，每页 50 个块。 - 第 5 页：返回的内容有 65,325 个字符，超出了工具的输出上限，被存到…`
- 同一脚本重跑，结论一致：
  `✗ Craft client: I'm stopping here, as you told me to on an error. Pages 1–4 verified (50 blocks each, 200 blocks total). T…`
- 参数面探测：
  ``blocks get --help`` 与 `blocks --help` → `have no offset, limit, page-size, filter or ID-list flag. Paging uses a cursor o…`
  （没有「跳过前 N 块」的参数，只能顺着 cursor 走）。

## 边界 / 反例

- 50 块/页与 65,325 字符这两个数字来自**嵌套 Craft 客户端的回报**（`python3 …` 的输出），
  切片里没有原始的 `blocks get` JSON；把它们当「本机观测」而不是协议常量。
- 上限是**工具输出**的上限，不是 Craft 文档的上限：同一页用 `--depth` 收窄或在客户端内分段取，
  可能避开；但切片没有验证「缩小 depth 后第 5 页能过」。
- 这条不否定「分页读取」本身：1–4 页的逐页校验是有效的，问题只在「最后一页失败 ⇒ 整篇验证失败/内容缺失」
  这个推断。正确做法是给出「已验证 200 块 / 第 5 页超出上限，未验证」的部分结论。
