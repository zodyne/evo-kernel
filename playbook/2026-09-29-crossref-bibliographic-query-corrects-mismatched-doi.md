---
id: crossref-bibliographic-query-corrects-mismatched-doi
type: lesson
status: validated
scope: global
domain: research
tags: [crossref, doi, semanticscholar, citation-verification, metadata]
triggers:
  - "凭记忆/二手来源写下的 DOI 能解析，但标题不是预期论文（失败信号：同刊另一篇）"
  - "核验参考文献 DOI 时 semanticscholar 搜索 API 返回 429 Too Many Requests"
  - "手上只有论文标题+作者，要反查正确的 DOI"
  - "把论文 DOI 写进文档/课程/参考文献前，要确认 DOI↔标题对应"
  - "crossref works/<doi> 返回的 title 与要引的论文不一致"
created: 2026-09-29
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0ebe6-88b8-74db-8897-c0680950f977
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [citation-pure-number-ref-doi-misread-crossref, unverified-arxiv-ids, arxiv-api-rate-limit]
---

# DOI 能解析 ≠ 是那篇论文：核对 crossref 返回的 title，对不上就按书目反查

## 主张

用 DOI 做引用核验时，`api.crossref.org/works/<doi>` 返回的 **title 必须与预期论文核对**——DOI 语法有效、请求能返回元数据，不代表它指向你要引的那篇。本会话中看似合理的 `10.1111/j.1467-9868.2008.00702.x` 解析出来是 **Two-Step Estimation for Inhomogeneous Spatial Point Processes**（同刊另一篇）；改用 `api.crossref.org/works?query.bibliographic=<标题+作者>` 按书目反查，才拿到正确的 `10.1111/j.1467-9868.2009.00698.x | On-Line Expectation–Maximization Algorithm for latent Data Models`。semanticscholar 无 key 的搜索 API 会直接 429，不能作为默认核验通道。

## 为什么

DOI 解析成功只证明「这个字符串是一条注册记录」，不证明记录内容是你想引的论文。标题记忆偏差 + 同刊同主题论文会让一个语法正确、查询成功的 DOI 悄悄指向错误来源。crossref 的 bibliographic 检索以标题/作者为输入，能反向锁定记录；而 semanticscholar 的匿名 search 端点在本会话被限流（429 且提示申请 key）。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- semanticscholar 搜索：`curl -s --max-time 25 "https://api.semanticscholar.org/graph/v1/paper/search?query=on-line+expectation+maximization+algorithm+latent+data+models&field..."` ↳ `{"message": "Too Many Requests. Please wait and try again or apply for a key for higher rate limits. https://www.semanti...`。
- crossref 按 DOI 取件：`for d in "10.1111/j.1467-9868.2008.00702.x" "10.1162/089976602753284446"; do echo "== $d =="; curl -s --max-time 25 "https://api.crossref.org/works/$d"...; done` ↳ `== 10.1111/j.1467-9868.2008.00702.x == title: Two-Step Estimation for Inhomogeneous Spatial Point Processes venue: Journ...`。
- crossref 按书目反查：`curl -s --max-time 25 "https://api.crossref.org/works?query.bibliographic=On-line+expectation+maximization+algorithm+latent+data+models+Cappe+Moulines"` ↳ `10.1111/j.1467-9868.2009.00698.x | On-Line Expectation–Maximization Algorithm for latent Data Models | Journal of the Ro...`。

## 边界 / 反例

- crossref 覆盖不到所有 DOI（新预印本、非注册机构）；查不到时不能反推论文不存在，改走 arXiv API/出版商页另核。
- `query.bibliographic` 是模糊检索，第一条命中不一定是目标，仍要人工核对标题/作者/年份。
- 本条不涉及 arXiv id 核验（见 `unverified-arxiv-ids`）或「纯数字被误当成页码」（见 `citation-pure-number-ref-doi-misread-crossref`）——那两条是相邻但不同的坑。

## 失败信号（未来命中即该想起本条）

- 引用/参考文献里的 DOI 反查出的 title 与正文引用的论文名不一致。
- 核验收尾只报了「DOI 能解析 / 请求返回 200」，没有比对返回的 title。
- 反复依赖 semanticscholar 匿名检索且一直拿不到结果（429）。
