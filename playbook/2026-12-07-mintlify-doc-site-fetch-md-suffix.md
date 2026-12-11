---
id: mintlify-doc-site-fetch-md-suffix
type: lesson
status: validated
scope: global
domain: doc-fetching
tags: [curl, mintlify, llms.txt, 文档抓取, markdown, timeout]
triggers:
  - "curl 抓文档站页面，正文没出来就 Operation timed out after 8005 milliseconds with 143079 bytes received"
  - "要读 Craft / mintlify 托管的帮助中心某页，HTML 里只有壳或半截内容（失败信号）"
  - "需要把在线文档转成纯文本喂给下一步处理，不想引 headless 浏览器"
  - "响应里出现 Documentation Index / craft-support.mintlify.site/llms.txt 这类线索"
  - "同一文档站有 .md 后缀的 URL，犹豫该抓哪个版本"
created: 2026-12-07
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a243d5-c07e-7085-8876-7d690b28ca1e
last_verified: 2026-12-07
superseded_by: null
schema_version: 1
related: [curl-max-time-timeout-empty-looks-like-no-match, http-200-may-be-bot-check-page, raw-github-download-timeout-use-jsdelivr-cdn]
---

# 抓 mintlify 托管文档站（Craft 帮助中心）：同路径加 `.md` 直接拿纯文本，抓 HTML 会超时

## 主张

对 mintlify 托管的文档站（本例 `support.craft.do`），把要读的那一页 URL 末尾加 `.md`
（`.../import-and-export/import` → `.../import-and-export/import/textbundle.md`，或 `.../write-and-edit/files-and-links.md`）
可以直接拿到 markdown 源文；抓 HTML 版本反而会在 `--max-time` 内收不完。

判据是响应体第一段：`.md` 版本开头就是
`> ## Documentation Index > Fetch the complete documentation index at: https://craft-support.mintlify.site/llms.txt`，
后面直接是正文；HTML 版本只有 `Import - Craft Help Center` 这类标题，而且 `curl` 以
`curl: (28) Operation timed out after 8005 milliseconds with 143079 bytes received` 收场。

## 为什么

mintlify 站点是客户端渲染的带壳页面，HTML 体积大（本例 8 秒收了 143 KB 还没完），
而 `.md` 是它的内容源，体积小、无脚本、可直接 `head`/`grep`。用 HTML 版本还会把「抓取超时」
误读成「这页没有我要的内容」——本例正是先按 HTML 抓，看到的是半截标题；换成 `.md` 后才读到
TextBundle 导入的说明段落。附带线索：站点给出的 `llms.txt` 索引可以用来批量列出可抓页面，
不必逐页猜 slug。

## 证据（切片命令 ↔ 结果）

- HTML 版本（失败）：`curl -fsSL --max-time 8 'https://support.craft.do/en/import-and-export/import' | python3 -c '... re.sub ...'` →
  `curl: (28) Operation timed out after 8005 milliseconds with 143079 bytes received 1:Import - Craft Help Center 2-Documen`（`-f` 下仍只是半截，且以超时退出）。
- `.md` 版本（成功）：`curl -fsSL --max-time 10 'https://support.craft.do/en/import-and-export/import/textbundle.md' | head -90` →
  `> ## Documentation Index > Fetch the complete documentation index at: https://craft-support.mintlify.site/llms.txt > Use`，其后是正文。
- 同一手法第二例：`curl -fsSL --max-time 10 'https://support.craft.do/en/write-and-edit/files-and-links.md' | head -115` → 直接输出该页文档内容。

## 边界 / 反例

- 只在 mintlify 系站点验证过；其他文档站不一定有 `.md` 路由，猜错时会 404，此时退回 `llms.txt` 索引或渲染方案。
- `.md` 版本是内容源，可能缺少站点上的嵌入组件/图片说明；要核对「页面上写了什么」时以 HTML 或截图为准。
- 即便 `.md` 也可能被 `--max-time` 截断（本例给了 10s 而非 8s）；拿到的文本仍应检查尾部是否完整，而不是只看 rc=0。
