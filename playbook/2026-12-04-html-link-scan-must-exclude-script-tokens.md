---
id: html-link-scan-must-exclude-script-tokens
type: lesson
status: validated
scope: global
domain: verification
tags: [html, dead-link, regex, false-positive, docs]
triggers:
  - "用脚本扫描文档 HTML 里的 href/src 相对引用，输出一批『-> … (absent)』死链候选"
  - "链接检查器报的目标名像 t,s / x,w,h,+cv.dataset.s 这类 JS 表达式 token，而不是路径"
  - "要下『这份文档有多少死链 / 搬迁会不会断链』的结论，手上有正则抽出的候选清单"
  - "批量归档或搬迁 HTML 文档前做链接自洽检查"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23f55-e9b7-757e-98d6-c88a58530210
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [package-html-deadlinks-missing-assets, docs-code-path-refs-existence-scan]
---

# 扫 HTML 链接先剔 `<script>` 与 `#`/`mailto:`/`data:`，否则内联 JS 标识符全变假死链

## 主张

扫 HTML 文档的相对链接时，只能取 `href=` / `src=` 的属性值，并且先剔掉 `<script>…</script>` 内容与 `#` / `mailto:` / `data:` 目标；若对整段文本抓"路径形 token"，内联 JS 的标识符会被当成链接，解析成 `<所在目录>/<token>` 后一律报 absent，产出一片**假死链**。

# 为什么

HTML 里同时存在三类"像路径的文本"：真正的属性值、内联脚本里的标识符/表达式、正文里的普通词。只用"不含空格且含 `/` 或 `.`"之类的正则去抓，三者无法区分；而假死链的危害不是噪声本身，是它会支撑一个错误结论——"文档断链严重，需要批量修/不能搬"。

# 证据（切片命令 ↔ 结果）

- `python3 -c 'import os,pathlib,re,subprocess,urllib.parse; ps={pathlib.Path(p) for p in subprocess.check_output(["git","ls-files","-co","--exclude-standard"...'`（文件集合来自 `git ls-files -co --exclude-standard`）输出：
  `docs/archive/uidesignv2.html:327: t,s -> docs/archive/t,s (absent)`
  `docs/archive/uidesignv2.html:371: x,w,h,+cv.dataset.s…`
- 判读：`t,s`、`x,w,h,+cv.dataset.s` 带逗号、`+` 和 `.dataset`，是 JS 语句片段而不是属性值 ⇒ 抽取器吃进了 `<script>`/表达式文本，再把它拼成本地路径判 absent。同一会话此前那次尝试直接 `✗ SyntaxError`（`File "<string>", line 9 … print(f"… {\"local only\" …`），说明这套"一行 Python 正则扫描"本身也脆，需要落成可重跑脚本再谈结论。

# 边界 / 反例

- 真实死链会用同样格式出现，"有假阳性"不等于整批 absent 都是假的：对每个候选回查属性形态（`rg -n '(href|src)=["'"'"'][^"'"'"']*<token>'`），只有出现在属性值里的才计入死链清单，并抽一条已知可解析的链接做阴性对照。
- 相对链接的"存在性"与"该不该修"是两件事：`docs/archive/`、历史设计稿里的引用按 `docs-code-path-refs-existence-scan` 的边界通常只需标注、不必修。
- 若只关心"搬迁会不会断链"，判据应改为"被引用资源是否随包一起搬"（见 `package-html-deadlinks-missing-assets`），而不是全站链接存活率。
