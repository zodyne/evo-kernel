---
id: rex-docs-llms-full-txt-and-md-suffix
type: lesson
status: validated
scope: global
domain: doc-fetching
tags: [rex, docs, llms-txt, llms-full, markdown, curl, sveltekit]
triggers:
  - "要查 Rex（superlogical.com/rex/docs）的某个行为/安装方式，curl 抓 HTML 只拿到壳或找不到正文"
  - "文档站有 llms.txt，纠结逐页抓还是整份拉下来 rg 关键词"
  - "抓到 `<page>/__data.json` 只有 171 字节，准备改走 headless 浏览器"
  - "在线文档一篇篇 curl 太慢，需要一次性拿到全文做 grep（Windows 安装 / server / SSH / forward）"
created: 2026-12-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23433-b91c-7591-9f39-a6accae09a02
last_verified: 2026-12-08
superseded_by: null
schema_version: 1
related: [mintlify-doc-site-fetch-md-suffix, craft-support-docs-md-suffix-llmstxt, curl-max-time-timeout-empty-looks-like-no-match]
---

# 查 Rex 文档：先拉 `llms-full.txt`（739 KB 全文）本地 rg，再对单页加 `.md`；`__data.json` 是死路

## 主张

`https://www.superlogical.com/rex/docs/llms.txt` 是索引，并明说"每页都可通过加后缀拿到 markdown"；真正省往返的是
`https://www.superlogical.com/rex/docs/llms-full.txt`——一份 **739804 字节**的全站合并文本，`curl -o` 下来后本地 `rg -n` 定位参数/段落，一次拉取可反复查。要精读某一页时在路径后加 `.md`（`…/rex/docs/windows/installation.md`）直接拿带 frontmatter 的源文；而 SvelteKit 的 `…/windows/installation/__data.json` 只有 **171 字节**，不是正文来源，别顺着它做 hydration 解析。

## 为什么

文档站是客户端渲染的壳页，抓 HTML 得到的是脚本与导航，正文要靠 hydration 数据或渲染；而 `.md` / `llms-full.txt` 是发布侧同时导出的纯文本面。逐页抓的代价是每换一个问题就多一轮 curl（本次在 HTML 里找下载链接连续空了十来条命令），全量文本一次到手后，`rg` 的每次命中都是零网络成本。

## 证据（切片命令 ↔ 结果）

- `curl -sL https://www.superlogical.com/rex/docs/llms.txt | head -80`
  → `# Rex Docs … Every page is also available as markdown by adding …`（索引 + 明示 markdown 可用）。
- `curl -sL --max-time 60 https://www.superlogical.com/rex/docs/llms-full.txt -o rex-full.txt && wc -c rex-full.txt`
  → `739804 rex-full.txt`；随后 `rg -n -i "powershell|cmd"` 命中 `4750:   rex -S ssh://alice@build.example.com ls`、`5222: …`，`rg -n "SSH with Windows|OpenSSH Server|administrators_authorized_keys"` 命中 `5605 / 5618`，`sed -n '6920,7020p'` 直接读到「Windows 上 Rex Server 只监听 …」原文。
- 单页 markdown：`curl -sL https://www.superlogical.com/rex/docs/windows/installation.md` → 开头 `--- title: "Installing on Windows" canonical_url: https://www.superlogical.com/rex/docs/windows/installation ---`，正文可直接 `sed -n '15,110p'` 读。
- 死路：`curl -sL https://www.superlogical.com/rex/docs/windows/installation/__data.json -o win-data.json && wc -c` → `171 win-data.json`，内容为空壳。
- 附带的索引面：`/rex/docs/search.json` 是一个 1178 条的 list（`{"href": "/installation", "page": "Installation", "heading": "", "text": …}`），适合按标题定位，不适合读正文。

## 边界 / 反例

- `llms-full.txt` 体积接近 1 MB，别整个读进上下文：先 `rg -n` 拿行号，再 `sed -n 'a,bp'` 取窗口（本次全程如此）。
- `.md` 后缀与 `llms-full.txt` 都是"发布方顺手导出"的产物，不保证任何站点都有；先看 `llms.txt` 有没有相应说明，别盲猜后缀。
- 站点是 SvelteKit，`__data.json` 存在但没内容，不能拿"能 200"当"能取正文"的证据。
