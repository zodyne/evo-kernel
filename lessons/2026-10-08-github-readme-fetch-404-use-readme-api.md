---
id: github-readme-fetch-404-use-readme-api
type: lesson
status: candidate
scope: global
domain: research
tags: [github, raw-githubusercontent, readme, 404, api]
triggers:
  - "抓某个 GitHub 仓库的 README/文档原文（curl raw.githubusercontent.com）"
  - "raw.githubusercontent.com/<owner>/<repo>/HEAD/README.md 返回 404（正文只有 404: Not Found）"
  - "不知道目标仓默认分支是 main 还是 master、入口文档是 .md 还是 .org/.rst"
  - "curl 抓 GitHub 文档后接 grep 无输出，分不清是抓取失败还是内容真没有（失败信号）"
  - "要按一手 README 写安装/集成步骤，不想凭记忆猜路径"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:cee62938-4c6d-4297-a609-4e21f9056be3
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [github-api-tree-inspect-before-clone, github-wrong-owner-path-silent-not-found, curl-max-time-timeout-empty-looks-like-no-match, raw-github-download-timeout-use-jsdelivr-cdn]
---

# 抓 GitHub README 不要猜文件名/分支：raw `HEAD/README.md` 会 404，用 API `/readme` 拿 canonical 路径

## 主张

抓 GitHub 仓库入口文档时，`https://raw.githubusercontent.com/<owner>/<repo>/HEAD/README.md`
这类「猜文件名 + 用 HEAD 当 ref」的 URL，任一假定不成立就返回 HTTP 404（body 仅 `404: Not Found`）。
不要猜：先 `https://api.github.com/repos/<owner>/<repo>/readme`，从返回 JSON 取 `name` / `download_url`
（API 按仓库默认分支解析，URL 里已带真实分支与后缀），再抓那个 URL。

## 为什么

`curl | grep` 会把 404 的失败表现成「无输出」，看起来像文档里没写要找的内容。
本例目标仓的入口文档是 `README.org`（默认分支 `main`），按 `HEAD/README.md` 抓两次都是 404。

## 证据（本会话命令 ↔ 结果）

- `curl -s -m 20 -L ".../manzaltu/claude-code-ide.el/HEAD/README.md" | grep -n -i "package!|use-package!|..."` → 无输出。
- 加 `-w '\nHTTP %{http_code} size=%{size_download}\n'` 重跑 → `HTTP 404 size=14`（两次）。
- `curl -s -m 20 https://api.github.com/repos/manzaltu/claude-code-ide.el/readme` 解析 →
  `README.org` + `https://raw.githubusercontent.com/manzaltu/claude-code-ide.el/main/README.org`。
- 按 API 返回的 `download_url` 抓取 → 正常拿到正文（Doom Emacs 小节可见）。

## 边界 / 反例

- `/readme` 只解析入口文档；要列全仓文件清单用 `git/trees?recursive=1`（见 related）。
- 匿名调用有速率限制，403 rate limit 不等于「文件不存在」。
- 要抓非默认分支上的具体文件时本 API 不适用，仍需先确定 ref 再按 `<ref>/<path>` 抓。
