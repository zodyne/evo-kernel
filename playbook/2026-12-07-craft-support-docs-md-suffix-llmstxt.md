---
id: craft-support-docs-md-suffix-llmstxt
type: lesson
status: validated
scope: global
domain: docs
tags: [craft, docs, mintlify, llms-txt, curl, markdown]
triggers:
  - "抓 Craft 帮助文档核对功能说明"
  - "curl support.craft.do 返回 MDX / JS 噪声、找不到正文（失败信号）"
  - "猜 Craft 文档 URL 得到 404"
  - "要从 Mintlify 文档站取原始 Markdown"
  - "需要 Craft 官方文档里某段原文作为回答依据"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24e4d-c813-70a6-8dc1-78def54d9ac4
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [mintlify-doc-site-fetch-md-suffix, craft-api-block-insert-chunking]
---

# 抓 Craft 帮助文档：URL 加 .md，先从 llms.txt 取路径

## 主张

`support.craft.do` 是 Mintlify 文档站。直接 curl HTML 页面拿到的是 MDX/JS 噪声（`_createMdxContent` 等），在路径后加 `.md` 才能得到干净 Markdown；路径不要猜，先读 `https://support.craft.do/llms.txt` 索引。

## 证据（2026-12-07 会话）

1. 抓 HTML 页面（`/en/write-and-edit/mermaid-diagrams`）：输出里是 `_provideComponents`、`_createMdxContent` 等前端代码，不是正文。
2. 同一路径加 `.md`（`/en/write-and-edit/mermaid-diagrams.md`）：返回正常 Markdown，首行即 `# Mermaid Diagrams`。
3. 猜路径 `write-and-edit/styling/default-page-styles` → `curl: (56) The requested URL returned error: 404`。
4. `https://support.craft.do/llms.txt` 可取到文档索引（含 Keyboard Shortcuts 等条目），用于拿真实路径。

## 规则 / 边界

1. 先取 `llms.txt` 找真实路径，不要按栏目名拼 URL。
2. 取正文统一用 `.md` 后缀；无后缀 HTML 只适合确认页面存在，不适合抽正文。
3. `.md` 返回的是文档源文（含标题、引用块等），比 HTML 更适合逐句核对功能描述。
