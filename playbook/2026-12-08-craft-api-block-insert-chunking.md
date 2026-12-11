---
id: craft-api-block-insert-chunking
type: lesson
status: validated
scope: global
domain: api-integration
tags: [craft, api, openapi, blocks, chunking, sync]
triggers:
  - "要通过 Craft API 把一篇 markdown 写入或更新到文档"
  - "Craft API 单次 POST /blocks 报 payload 过大，或写入内容被截断（失败信号）"
  - "要确认 Craft API 的基址与作用域（connect.craft.do/links/<linkId>/api/v1）"
  - "写文件↔Craft 文档同步工具，纠结按整篇提交还是按块分批提交"
  - "要读取 Craft 文档内容做对账，不知道 GET /blocks 返回什么结构"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24630-ed37-72ee-9f1e-88a7632f3152
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [craft-support-docs-md-suffix-llmstxt, craft-appintents-metadata-enumerate-shortcuts]
---

# Craft API 是"按文档链接 + 块级"的：写入走 `POST /blocks`，整篇要客户端分批插入

## 主张

Craft 的 HTTP API 不是"整篇文档覆盖"式的：基址是
`https://connect.craft.do/links/<linkId>/api/v1`（随文档分享链接走），写入用 `POST /blocks`
（"Insert content into any document in the space"，内容可以是结构化 JSON blocks），读取用 `GET /blocks`
（返回 page 对象，含 `type / id / title / markdown / content`）。
单次插入有 payload 上限，参考实现特意留了保守的 `defaultInsertChunkBytes`，所以整篇文档必须由客户端**分块**提交；
"替换整篇"也要客户端自己组合（参考实现的 `ReplaceDocumentContent` 是先清空再插入）。

## 为什么

把"同步一篇文档"实现成一次大 POST，会在文档变长后才暴露问题（体积型失败，早期小样本全绿）；
而分块阈值、清空/重建的顺序一旦写错，结果是内容重复或半篇残留。先在协议层认清"块级 + 每 link 一个 base URL"，
才能把幂等键（文档 id / block id）和分块边界设计对。

## 证据（切片命令 ↔ 结果）

- 解析 third-party OpenAPI（`craft-mcp` 的 `openapi.json`，892473 bytes）：
  `Info: 1.0.0 [{'url': 'https://connect.craft.do/links/<linkId>/api/v1', 'description': 'API Server for API for All Docume…'`。
- 同一 spec 的路径摘要：`--- POST /blocks --- Insert content into any document in the space. Content can be provided as structured JSON blocks…`。
- `GET /blocks` 的响应 schema：`page required: ['type', 'id', 'title', 'markdown', 'content'] title {'type': 'object', 'properties': {'value': …`。
- 参考客户端源码 grep：`20: // defaultInsertChunkBytes is a conservative default to avoid Craft API payload limits.`
  与 `// ReplaceDocumentContent replaces a document's content by clearing …`（`craft-cli` 快照）。

## 边界 / 反例

- 证据来自第三方快照（craft-mcp 的 OpenAPI、craft-cli 源码），**不是** Craft 官方 API 文档；版本写着 1.0.0，
  字段与路径可能随官方变更，落地前应用真实 link 做一次最小读写探针。
- 切片只看到"存在保守 chunk 默认值"这一注释，**没有**官方上限数字；不要把某个具体字节数当契约写死。
- `GET /blocks` 返回 `markdown` 只说明该响应带 markdown 字段，不代表无损往返（样式/嵌套块语义未验证）。
- 本条只覆盖块级读写与分批；鉴权头、错误码、限流未在本次证据中出现。
